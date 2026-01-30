import 'dart:isolate';
import 'dart:convert';
import 'package:serverpod/serverpod.dart';

class IsolateProcessorService {
  Future<List<Map<String, dynamic>>> processLargeJsonDataset(
    String jsonData,
  ) async {
    final receivePort = ReceivePort();
    
    await Isolate.spawn(
      _processJsonInIsolate,
      _IsolateMessage(
        sendPort: receivePort.sendPort,
        jsonData: jsonData,
      ),
    );
    
    final result = await receivePort.first as List<Map<String, dynamic>>;
    
    return result;
  }
  
  static void _processJsonInIsolate(_IsolateMessage message) {
    try {
      final List<dynamic> rawData = jsonDecode(message.jsonData);
      final processed = <Map<String, dynamic>>[];
      
      for (final item in rawData) {
        if (item is Map<String, dynamic>) {
          final processedItem = _transformJsonItem(item);
          if (processedItem != null) {
            processed.add(processedItem);
          }
        }
      }
      
      message.sendPort.send(processed);
    } catch (e) {
      message.sendPort.send(<Map<String, dynamic>>[]);
    }
  }
  
  static Map<String, dynamic>? _transformJsonItem(Map<String, dynamic> item) {
    final transformed = <String, dynamic>{};
    
    for (final entry in item.entries) {
      if (entry.value is String) {
        transformed[entry.key] = entry.value;
      } else if (entry.value is num) {
        transformed[entry.key] = entry.value;
      } else if (entry.value is Map) {
        transformed[entry.key] = entry.value;
      } else if (entry.value is List) {
        transformed[entry.key] = entry.value;
      }
    }
    
    return transformed.isNotEmpty ? transformed : null;
  }
  
  Future<Map<String, dynamic>> processGitHubArchiveWithIsolates(
    List<String> jsonLines,
  ) async {
    final chunkSize = (jsonLines.length / 4).ceil();
    final chunks = <List<String>>[];
    
    for (var i = 0; i < jsonLines.length; i += chunkSize) {
      final end = (i + chunkSize < jsonLines.length) ? i + chunkSize : jsonLines.length;
      chunks.add(jsonLines.sublist(i, end));
    }
    
    final results = await Future.wait(
      chunks.map((chunk) => _processChunkInIsolate(chunk)),
    );
    
    final allEvents = results.expand((r) => r).toList();
    
    return {
      'totalEvents': allEvents.length,
      'processedChunks': chunks.length,
      'events': allEvents,
    };
  }
  
  Future<List<Map<String, dynamic>>> _processChunkInIsolate(
    List<String> jsonLines,
  ) async {
    final receivePort = ReceivePort();
    
    await Isolate.spawn(
      _processChunkWorker,
      _ChunkMessage(
        sendPort: receivePort.sendPort,
        jsonLines: jsonLines,
      ),
    );
    
    return await receivePort.first as List<Map<String, dynamic>>;
  }
  
  static void _processChunkWorker(_ChunkMessage message) {
    final events = <Map<String, dynamic>>[];
    
    for (final line in message.jsonLines) {
      try {
        if (line.trim().isNotEmpty) {
          final json = jsonDecode(line);
          if (json is Map<String, dynamic>) {
            events.add(json);
          }
        }
      } catch (e) {
        continue;
      }
    }
    
    message.sendPort.send(events);
  }
}

class _IsolateMessage {
  final SendPort sendPort;
  final String jsonData;
  
  _IsolateMessage({required this.sendPort, required this.jsonData});
}

class _ChunkMessage {
  final SendPort sendPort;
  final List<String> jsonLines;
  
  _ChunkMessage({required this.sendPort, required this.jsonLines});
}
