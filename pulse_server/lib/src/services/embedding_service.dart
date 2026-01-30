import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

class EmbeddingService {
  static const String _huggingfaceApiUrl = 'https://api-inference.huggingface.co/pipeline/feature-extraction/sentence-transformers/all-MiniLM-L6-v2';
  final String? _apiKey;
  
  EmbeddingService({String? apiKey}) : _apiKey = apiKey;

  Future<List<double>> generateEmbedding(String text) async {
    if (_apiKey != null && _apiKey!.isNotEmpty) {
      try {
        return await _generateHuggingFaceEmbedding(text);
      } catch (e) {
        print('HuggingFace API failed, falling back to local: $e');
      }
    }
    
    return _generateLocalEmbedding(text);
  }

  Future<List<double>> _generateHuggingFaceEmbedding(String text) async {
    final response = await http.post(
      Uri.parse(_huggingfaceApiUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'inputs': text}),
    );

    if (response.statusCode == 200) {
      final List<dynamic> embedding = jsonDecode(response.body);
      return embedding.cast<double>();
    } else {
      throw Exception('Failed to generate embedding: ${response.statusCode}');
    }
  }

  List<double> _generateLocalEmbedding(String text) {
    final cleaned = text.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), ' ');
    final words = cleaned.split(RegExp(r'\s+'))
        .where((w) => w.length > 2)
        .toList();
    
    final embedding = List<double>.filled(384, 0.0);
    final wordWeights = <String, double>{};
    
    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      final positionWeight = 1.0 / (1.0 + math.log(i + 1));
      wordWeights[word] = (wordWeights[word] ?? 0.0) + positionWeight;
    }
    
    final sortedWords = wordWeights.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    for (var i = 0; i < sortedWords.length && i < 384; i++) {
      final word = sortedWords[i].key;
      final weight = sortedWords[i].value;
      
      for (var j = 0; j < word.length && j < 10; j++) {
        final charCode = word.codeUnitAt(j);
        final idx = (charCode * (i + 1) + j) % 384;
        embedding[idx] += weight * (1.0 - j * 0.1);
      }
    }
    
    final bigramBoost = _extractBigrams(words);
    for (var i = 0; i < bigramBoost.length && i < 384; i++) {
      embedding[i] += bigramBoost[i] * 0.5;
    }
    
    final magnitude = math.sqrt(embedding.fold(0.0, (sum, val) => sum + val * val));
    if (magnitude > 0) {
      for (var i = 0; i < embedding.length; i++) {
        embedding[i] /= magnitude;
      }
    }
    
    return embedding;
  }

  List<double> _extractBigrams(List<String> words) {
    final bigrams = <String, double>{};
    final embedding = List<double>.filled(384, 0.0);
    
    for (var i = 0; i < words.length - 1; i++) {
      final bigram = '${words[i]}_${words[i + 1]}';
      bigrams[bigram] = (bigrams[bigram] ?? 0.0) + 1.0;
    }
    
    for (final entry in bigrams.entries) {
      final hash = entry.key.hashCode.abs();
      final idx = hash % 384;
      embedding[idx] += entry.value;
    }
    
    return embedding;
  }

  double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;
    
    double dotProduct = 0.0;
    double magnitudeA = 0.0;
    double magnitudeB = 0.0;
    
    for (var i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      magnitudeA += a[i] * a[i];
      magnitudeB += b[i] * b[i];
    }
    
    final magnitude = math.sqrt(magnitudeA) * math.sqrt(magnitudeB);
    return magnitude > 0 ? dotProduct / magnitude : 0.0;
  }

  Future<List<Map<String, dynamic>>> batchGenerateEmbeddings(
    List<String> texts,
  ) async {
    final results = <Map<String, dynamic>>[];
    
    for (var i = 0; i < texts.length; i++) {
      try {
        final embedding = await generateEmbedding(texts[i]);
        results.add({
          'index': i,
          'text': texts[i],
          'embedding': embedding,
        });
      } catch (e) {
        print('Error generating embedding for text $i: $e');
      }
    }
    
    return results;
  }
}
