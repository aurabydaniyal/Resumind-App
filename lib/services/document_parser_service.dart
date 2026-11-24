import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

class ParsedResumeFile {
  final String fileName;
  final String extractedText;
  final int sizeBytes;

  const ParsedResumeFile({
    required this.fileName,
    required this.extractedText,
    required this.sizeBytes,
  });
}

class DocumentParserService {
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB

  Future<ParsedResumeFile?> pickAndExtractResume() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'docx', 'txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    final size = file.size;
    if (size > maxFileSizeBytes) {
      throw Exception('File is too large. Maximum supported size is 10 MB.');
    }

    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Could not read the selected file.');
    }

    final ext = (file.extension ?? '').toLowerCase();
    String extracted;
    if (ext == 'pdf') {
      extracted = _extractPdfText(bytes);
    } else if (ext == 'docx') {
      extracted = _extractDocxText(bytes);
    } else if (ext == 'txt') {
      extracted = utf8.decode(bytes, allowMalformed: true);
    } else {
      throw Exception('Unsupported file format. Please upload PDF, DOCX, or TXT.');
    }

    final cleaned = _cleanText(extracted);
    if (cleaned.length < 30) {
      throw Exception(
        'Could not extract enough readable text from this file. If it is a scanned image PDF, please paste your resume text directly.',
      );
    }

    final clamped =
        cleaned.length > 40000 ? cleaned.substring(0, 40000) : cleaned;

    return ParsedResumeFile(
      fileName: file.name,
      extractedText: clamped,
      sizeBytes: bytes.length,
    );
  }

  String _extractPdfText(Uint8List bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      return extractor.extractText();
    } finally {
      document.dispose();
    }
  }

  String _extractDocxText(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final docEntry = archive.files.where((f) => f.name == 'word/document.xml');
    if (docEntry.isEmpty) {
      throw Exception('Invalid DOCX structure. Unable to read document content.');
    }

    final contentBytes = docEntry.first.content as List<int>;
    final xmlString = utf8.decode(contentBytes, allowMalformed: true);
    final document = XmlDocument.parse(xmlString);

    final buffer = StringBuffer();
    final paragraphs = document.findAllElements('w:p');
    for (final p in paragraphs) {
      final lineBuffer = StringBuffer();
      for (final node in p.descendants) {
        if (node is XmlElement) {
          if (node.name.qualified == 'w:t') {
            lineBuffer.write(node.innerText);
          } else if (node.name.qualified == 'w:tab') {
            lineBuffer.write('  ');
          } else if (node.name.qualified == 'w:br') {
            lineBuffer.write('\n');
          }
        }
      }
      final line = lineBuffer.toString().trim();
      if (line.isNotEmpty) {
        buffer.writeln(line);
      }
    }
    return buffer.toString();
  }

  String _cleanText(String raw) {
    return raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
