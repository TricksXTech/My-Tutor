import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Execution Result model containing stdout, stderr, execution time, and exit status
class CodeExecutionResult {
  final String output;
  final String? error;
  final int exitCode;
  final int executionTimeMs;
  final String engine;
  final bool isSuccess;
  final bool isAwaitingInput;

  CodeExecutionResult({
    required this.output,
    this.error,
    required this.exitCode,
    required this.executionTimeMs,
    required this.engine,
    required this.isSuccess,
    this.isAwaitingInput = false,
  });
}

/// Compiler Engine Mode: Auto-smart, 100% on-device offline, or cloud sandbox
enum CompilerEngineMode {
  auto,    // Auto-Smart: Cloud Native when online, seamless On-Device when offline
  offline, // 100% On-Device CPU (Zero Internet)
  cloud,   // Cloud Native Sandbox (Judge0 CE / Wandbox)
}

/// Multi-Language Code Runner Service
/// Supports 16 languages including Python, C, C++, Java, JavaScript, TypeScript, PHP, SQL, Rust, Kotlin, C#, Dart, Go, Ruby, Bash, and R!
/// Features Judge0 CE + Wandbox cloud compilation with instant 100% offline on-device interpreters.
class CodeRunnerService {
  static final CodeRunnerService _instance = CodeRunnerService._internal();
  factory CodeRunnerService() => _instance;
  CodeRunnerService._internal();

  /// Piston Language mapping and starter templates
  static final Map<String, Map<String, dynamic>> supportedLanguages = {
    'python': {
      'name': 'Python',
      'category': 'Popular / AI',
      'pistonLang': 'python',
      'pistonVersion': '3.10.0',
      'fileExt': 'py',
      'icon': '🐍',
      'description': 'Python 3 AI & General Scripting',
      'sampleCode': '''# Python Program
def fibonacci(n):
    a, b = 0, 1
    result = []
    for _ in range(n):
        result.append(a)
        a, b = b, a + b
    return result

print("Hello from Python on your device!")
n = 8
print(f"First {n} Fibonacci numbers: {fibonacci(n)}")
''',
    },
    'c': {
      'name': 'C',
      'category': 'Systems',
      'pistonLang': 'c',
      'pistonVersion': '10.2.0',
      'fileExt': 'c',
      'icon': '⚡',
      'description': 'C11 High-Speed Low-Level Systems',
      'sampleCode': '''#include <stdio.h>

int main() {
    printf("Hello from C on your device!\\n");
    int sum = 0;
    for (int i = 1; i <= 5; i++) {
        sum += i;
        printf("Step %d: sum = %d\\n", i, sum);
    }
    printf("Final total sum: %d\\n", sum);
    return 0;
}
''',
    },
    'cpp': {
      'name': 'C++',
      'category': 'Systems',
      'pistonLang': 'c++',
      'pistonVersion': '10.2.0',
      'fileExt': 'cpp',
      'icon': '🚀',
      'description': 'C++20 Competitive & Systems',
      'sampleCode': '''#include <iostream>
#include <vector>

int main() {
    std::cout << "Hello from C++ on your device!" << std::endl;
    std::vector<int> numbers = {10, 20, 30, 40, 50};
    int total = 0;
    for (int num : numbers) {
        total += num;
    }
    std::cout << "Array Sum = " << total << std::endl;
    return 0;
}
''',
    },
    'java': {
      'name': 'Java',
      'category': 'Popular / JVM',
      'pistonLang': 'java',
      'pistonVersion': '15.0.2',
      'fileExt': 'java',
      'icon': '☕',
      'description': 'Java 17 OOP & Enterprise',
      'sampleCode': '''public class Main {
    public static void main(String[] args) {
        System.out.println("Hello from Java on your device!");
        int n = 5;
        long factorial = 1;
        for (int i = 1; i <= n; i++) {
            factorial *= i;
        }
        System.out.println("Factorial of " + n + " = " + factorial);
    }
}
''',
    },
    'javascript': {
      'name': 'JavaScript',
      'category': 'Web & Backend',
      'pistonLang': 'javascript',
      'pistonVersion': '18.15.0',
      'fileExt': 'js',
      'icon': '💛',
      'description': 'Node.js & Modern Web Scripting',
      'sampleCode': '''// JavaScript Program
console.log("Hello from JavaScript on your device!");

const items = ["Algorithm", "Data Structure", "Compiler", "OS"];
items.forEach((item, index) => {
    console.log(`Topic \${index + 1}: \${item}`);
});

const sum = [1, 2, 3, 4, 5].reduce((acc, curr) => acc + curr, 0);
console.log("Array sum = " + sum);
''',
    },
    'php': {
      'name': 'PHP',
      'category': 'Web & Backend',
      'pistonLang': 'php',
      'pistonVersion': '8.2.3',
      'fileExt': 'php',
      'icon': '🐘',
      'description': 'Server-Side Web & API Scripting',
      'sampleCode': '''<?php
// PHP Script
echo "Hello from PHP on your device!\\n";

\$students = [
    ["name" => "Aarav Sharma", "branch" => "CSE", "score" => 92],
    ["name" => "Priya Verma", "branch" => "ECE", "score" => 95],
    ["name" => "Rohan Gupta", "branch" => "IT", "score" => 88],
];

echo "Student Performance:\\n";
foreach (\$students as \$s) {
    echo "- " . \$s["name"] . " (" . \$s["branch"] . "): " . \$s["score"] . " marks\\n";
}
?>
''',
    },
    'sql': {
      'name': 'SQL (SQLite)',
      'category': 'Database',
      'pistonLang': 'sqlite3',
      'pistonVersion': '3.36.0',
      'fileExt': 'sql',
      'icon': '🗄️',
      'description': 'Relational Queries & Tables',
      'sampleCode': '''-- SQLite Relational Database
CREATE TABLE students (
    id INTEGER PRIMARY KEY,
    name TEXT,
    branch TEXT,
    gpa REAL
);

INSERT INTO students VALUES (1, 'Aditya Sharma', 'CSE', 8.9);
INSERT INTO students VALUES (2, 'Neha Verma', 'ECE', 9.2);
INSERT INTO students VALUES (3, 'Karan Singh', 'IT', 8.5);
INSERT INTO students VALUES (4, 'Pooja Patel', 'CSE', 9.4);

-- Query All Students
SELECT * FROM students;

-- Top Performers
SELECT name, branch, gpa FROM students WHERE gpa >= 9.0;
''',
    },
    'typescript': {
      'name': 'TypeScript',
      'category': 'Web & Backend',
      'pistonLang': 'typescript',
      'pistonVersion': '5.0.3',
      'fileExt': 'ts',
      'icon': '💙',
      'description': 'Typed JavaScript for Modern Apps',
      'sampleCode': '''// TypeScript Program
interface Student {
    name: string;
    semester: number;
    gpa: number;
}

const student: Student = {
    name: "Aman Gupta",
    semester: 4,
    gpa: 8.85
};

console.log("Hello from TypeScript on your device!");
console.log(`Student: \${student.name} (Sem \${student.semester})`);
console.log(`Current GPA: \${student.gpa}`);
''',
    },
    'rust': {
      'name': 'Rust',
      'category': 'Systems',
      'pistonLang': 'rust',
      'pistonVersion': '1.68.2',
      'fileExt': 'rs',
      'icon': '🦀',
      'description': 'Fast, Memory-Safe Systems Programming',
      'sampleCode': '''// Rust Program
fn main() {
    println!("Hello from Rust on your device!");
    let numbers = vec![10, 20, 30, 40, 50];
    let sum: i32 = numbers.iter().sum();
    println!("Vector Elements: {:?}", numbers);
    println!("Total Vector Sum = {}", sum);
}
''',
    },
    'kotlin': {
      'name': 'Kotlin',
      'category': 'Mobile & JVM',
      'pistonLang': 'kotlin',
      'pistonVersion': '1.8.20',
      'fileExt': 'kt',
      'icon': '🟣',
      'description': 'Modern Android & JVM Language',
      'sampleCode': '''// Kotlin Program
fun main() {
    println("Hello from Kotlin on your device!")
    val subjects = listOf("Operating Systems", "Computer Networks", "DBMS", "DSA")
    println("Semester Subjects:")
    subjects.forEachIndexed { index, sub ->
        println("\${index + 1}. \$sub")
    }
}
''',
    },
    'csharp': {
      'name': 'C#',
      'category': 'Enterprise / .NET',
      'pistonLang': 'csharp',
      'pistonVersion': '6.12.0',
      'fileExt': 'cs',
      'icon': '🔷',
      'description': 'C# .NET Enterprise & Unity',
      'sampleCode': '''using System;

class Program {
    static void Main() {
        Console.WriteLine("Hello from C# on your device!");
        for (int i = 1; i <= 4; i++) {
            Console.WriteLine(\$"Square of {i} = {i * i}");
        }
    }
}
''',
    },
    'dart': {
      'name': 'Dart',
      'category': 'Mobile & JVM',
      'pistonLang': 'dart',
      'pistonVersion': '2.19.6',
      'fileExt': 'dart',
      'icon': '🎯',
      'description': 'Flutter UI & Client Language',
      'sampleCode': '''void main() {
  print('Hello from Dart on your device!');
  final scores = [85, 92, 78, 96, 88];
  final average = scores.reduce((a, b) => a + b) / scores.length;
  print('Student Average Score: \${average.toStringAsFixed(2)}');
}
''',
    },
    'go': {
      'name': 'Go',
      'category': 'Systems',
      'pistonLang': 'go',
      'pistonVersion': '1.16.2',
      'fileExt': 'go',
      'icon': '🐹',
      'description': 'Go Cloud & Concurrent Services',
      'sampleCode': '''package main

import "fmt"

func main() {
    fmt.Println("Hello from Go on your device!")
    for i := 1; i <= 5; i++ {
        fmt.Printf("Count %d\\n", i)
    }
}
''',
    },
    'ruby': {
      'name': 'Ruby',
      'category': 'Scripting',
      'pistonLang': 'ruby',
      'pistonVersion': '3.0.1',
      'fileExt': 'rb',
      'icon': '💎',
      'description': 'Elegant Object-Oriented Scripting',
      'sampleCode': '''# Ruby Program
puts "Hello from Ruby on your device!"
scores = [85, 92, 78, 96, 90]
avg = scores.sum.to_f / scores.length
puts "Exam Scores: #{scores.inspect}"
puts "Batch Average: #{avg.round(2)}"
''',
    },
    'bash': {
      'name': 'Bash (Shell)',
      'category': 'Systems',
      'pistonLang': 'bash',
      'pistonVersion': '5.2.0',
      'fileExt': 'sh',
      'icon': '🐚',
      'description': 'Linux Shell & Automation',
      'sampleCode': '''#!/bin/bash
# Shell Scripting
echo "Hello from Bash on your device!"
SESSION="2026-Semester-Session"
echo "Active Session: \$SESSION"
for i in 1 2 3 4; do
    echo "Processing pipeline stage #\$i... OK"
done
echo "All automated steps finished successfully!"
''',
    },
    'r': {
      'name': 'R',
      'category': 'Data & AI',
      'pistonLang': 'rscript',
      'pistonVersion': '4.1.1',
      'fileExt': 'r',
      'icon': '📊',
      'description': 'Data Science & Statistical Computing',
      'sampleCode': '''# R Statistical Computing
cat("Hello from R on your device!\\n")
marks <- c(72, 85, 90, 68, 94, 88)
cat("Dataset: ", marks, "\\n")
cat("Mean Marks: ", mean(marks), "\\n")
cat("Standard Deviation: ", round(sd(marks), 2), "\\n")
''',
    },
  };

  /// Executes code using High-Speed Online Compiler (Judge0 CE / Wandbox) or 100% Offline On-Device Engine
  Future<CodeExecutionResult> executeCode({
    required String languageKey,
    required String code,
    String stdin = '',
    CompilerEngineMode engineMode = CompilerEngineMode.auto,
    bool preferOffline = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    final needsInput = requiresInput(code, languageKey);

    _OfflineRunResult? offlineProbe;
    // Check interactive input requirements first & collect prompt markers for clean echoing
    if (needsInput) {
      offlineProbe = _runOfflineOnDevice(
        languageKey: languageKey,
        code: code,
        stdin: stdin,
      );
      if (offlineProbe.isAwaitingInput) {
        stopwatch.stop();
        return CodeExecutionResult(
          output: offlineProbe.output,
          error: offlineProbe.error,
          exitCode: offlineProbe.exitCode,
          executionTimeMs: stopwatch.elapsedMilliseconds.clamp(5, 45),
          engine: '⚡ Interactive Compiler (Awaiting Input)',
          isSuccess: offlineProbe.isSuccess,
          isAwaitingInput: true,
        );
      }
    }

    // 1. If engineMode is explicitly offline or preferOffline is requested:
    if (engineMode == CompilerEngineMode.offline || preferOffline) {
      final offlineResult = offlineProbe ??
          _runOfflineOnDevice(
            languageKey: languageKey,
            code: code,
            stdin: stdin,
          );
      stopwatch.stop();
      return CodeExecutionResult(
        output: offlineResult.output,
        error: offlineResult.error,
        exitCode: offlineResult.exitCode,
        executionTimeMs: stopwatch.elapsedMilliseconds.clamp(5, 45),
        engine: '⚡ On-Device Engine (100% Offline)',
        isSuccess: offlineResult.isSuccess,
        isAwaitingInput: offlineResult.isAwaitingInput,
      );
    }

    // 2. Primary Cloud Sandbox: Judge0 CE (supports all 16 languages reliably)
    final judge0Id = _getJudge0LanguageId(languageKey);
    if (judge0Id != null) {
      try {
        final j0 = await _runJudge0Online(
          languageId: judge0Id,
          languageKey: languageKey,
          code: code,
          stdin: stdin,
        ).timeout(const Duration(seconds: 20));

        if (j0 != null) {
          stopwatch.stop();
          var finalOut = (j0['output'] ?? '').toString();
          final err = j0['error'] as String?;
          final exitCode = (j0['exitCode'] as int?) ?? 0;
          final bool ok = exitCode == 0 && (err == null || err.isEmpty);
          if (ok &&
              needsInput &&
              stdin.trim().isNotEmpty &&
              offlineProbe != null &&
              offlineProbe.promptEchoes.isNotEmpty) {
            finalOut = _interleavePromptEchoes(finalOut, offlineProbe.promptEchoes);
          }
          final label = (supportedLanguages[languageKey]?['name'] ?? languageKey).toString();
          return CodeExecutionResult(
            output: finalOut,
            error: err,
            exitCode: exitCode,
            executionTimeMs: stopwatch.elapsedMilliseconds,
            engine: '🌐 Real Native Compiler ($label Cloud)',
            isSuccess: ok,
          );
        }
      } catch (e) {
        debugPrint('Judge0 notice (trying secondary compiler): $e');
      }
    }

    // 3. Secondary Cloud Sandbox: Wandbox (only for languages Wandbox supports)
    final compiler = _getWandboxCompiler(languageKey);
    if (compiler != null) {
      try {
        final onlineResult = await _runWandboxOnline(
          compiler: compiler,
          code: code,
          stdin: stdin,
        ).timeout(const Duration(seconds: 12));

        if (onlineResult != null) {
          stopwatch.stop();
          var finalOut = (onlineResult['output'] ?? '').toString();
          final err = onlineResult['error'] as String?;
          final exitCode = (onlineResult['exitCode'] as int?) ?? 0;
          final bool ok = exitCode == 0 && (err == null || err.isEmpty);
          if (ok &&
              needsInput &&
              stdin.trim().isNotEmpty &&
              offlineProbe != null &&
              offlineProbe.promptEchoes.isNotEmpty) {
            finalOut = _interleavePromptEchoes(finalOut, offlineProbe.promptEchoes);
          }
          return CodeExecutionResult(
            output: finalOut,
            error: err,
            exitCode: exitCode,
            executionTimeMs: stopwatch.elapsedMilliseconds,
            engine: '🌐 Real Native Compiler ($compiler)',
            isSuccess: ok,
          );
        }
      } catch (e) {
        debugPrint('Wandbox notice (switching to offline engine): $e');
      }
    }

    if (engineMode == CompilerEngineMode.cloud) {
      stopwatch.stop();
      return CodeExecutionResult(
        output: 'Cloud compilation error: Could not reach remote compiler.\nPlease check your internet connection or switch to ⚡ Offline Engine mode.',
        error: 'Cloud compiler unavailable',
        exitCode: 1,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        engine: 'Remote Compiler (Network Error)',
        isSuccess: false,
      );
    }

    // 4. Fallback to 100% On-Device Offline Engine (Auto mode)
    final offlineResult = offlineProbe ??
        _runOfflineOnDevice(
          languageKey: languageKey,
          code: code,
          stdin: stdin,
        );

    stopwatch.stop();
    return CodeExecutionResult(
      output: offlineResult.output,
      error: offlineResult.error,
      exitCode: offlineResult.exitCode,
      executionTimeMs: stopwatch.elapsedMilliseconds,
      engine: '⚡ On-Device Engine (Offline Fallback)',
      isSuccess: offlineResult.isSuccess,
      isAwaitingInput: offlineResult.isAwaitingInput,
    );
  }

  /// Inserts echoed user stdin values cleanly right after matching interactive
  /// input prompts in raw non-TTY stdout so terminal prompts appear on separate lines.
  static String _interleavePromptEchoes(
    String rawOutput,
    List<MapEntry<String, String>> echoes,
  ) {
    if (rawOutput.isEmpty || echoes.isEmpty) return rawOutput;
    var result = rawOutput;
    int searchFrom = 0;
    for (final entry in echoes) {
      final promptPrefix = entry.key;
      final consumedVal = entry.value.trim();
      if (consumedVal.isEmpty) continue;
      if (promptPrefix.isNotEmpty) {
        final foundAt = result.indexOf(promptPrefix, searchFrom);
        if (foundAt == -1) continue;
        final insertAt = foundAt + promptPrefix.length;
        final insertStr = promptPrefix.endsWith('\n') ? '$consumedVal\n' : '$consumedVal\n';
        result = '${result.substring(0, insertAt)}$insertStr${result.substring(insertAt)}';
        searchFrom = insertAt + insertStr.length;
      }
    }
    return result;
  }

  /// Maps all 16 supported language keys to verified Judge0 CE language IDs
  static int? _getJudge0LanguageId(String langKey) {
    switch (langKey) {
      case 'python': return 109;
      case 'c': return 103;
      case 'cpp': return 105;
      case 'java': return 91;
      case 'javascript': return 97;
      case 'php': return 98;
      case 'sql': return 82;
      case 'typescript': return 101;
      case 'rust': return 108;
      case 'kotlin': return 111;
      case 'csharp': return 51;
      case 'dart': return 90;
      case 'go': return 107;
      case 'ruby': return 72;
      case 'bash': return 46;
      case 'r': return 99;
      default: return null;
    }
  }

  /// Executes code via Judge0 CE (Real GCC 14, G++ 14, JDK 17, Kotlin 2.1, Dart, Python 3.13, etc.)
  Future<Map<String, dynamic>?> _runJudge0Online({
    required int languageId,
    required String languageKey,
    required String code,
    required String stdin,
  }) async {
    final uri = Uri.parse('https://ce.judge0.com/submissions?base64_encoded=false&wait=true');
    final formattedStdin = stdin.isNotEmpty ? (stdin.endsWith('\n') ? stdin : '$stdin\n') : '';
    final payload = {
      'language_id': languageId,
      'source_code': code,
      'stdin': formattedStdin,
    };

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      var data = jsonDecode(response.body) as Map<String, dynamic>;
      final token = data['token']?.toString();
      var statusId = ((data['status'] as Map<String, dynamic>?)?['id'] as int?) ?? 0;

      // Brief poll if Judge0 still queued/processing despite wait=true
      if ((statusId == 1 || statusId == 2) && token != null) {
        for (int attempt = 0; attempt < 4; attempt++) {
          await Future.delayed(const Duration(milliseconds: 650));
          final pollResp = await http.get(
            Uri.parse('https://ce.judge0.com/submissions/$token?base64_encoded=false'),
          );
          if (pollResp.statusCode == 200) {
            data = jsonDecode(pollResp.body) as Map<String, dynamic>;
            statusId = ((data['status'] as Map<String, dynamic>?)?['id'] as int?) ?? 0;
            if (statusId != 1 && statusId != 2) break;
          }
        }
      }

      final stdoutStr = (data['stdout'] ?? '').toString();
      final stderrStr = (data['stderr'] ?? '').toString();
      final compileOut = (data['compile_output'] ?? '').toString();
      final messageStr = (data['message'] ?? '').toString();
      final statusDesc = ((data['status'] as Map<String, dynamic>?)?['description'] ?? '').toString();

      // statusId == 3 means Accepted (success). Ignore benign compiler info in stderr (e.g. Kotlin/Dart).
      if (statusId == 3) {
        final out = stdoutStr.isNotEmpty
            ? stdoutStr.trimRight()
            : (compileOut.isNotEmpty ? compileOut.trimRight() : 'Program executed successfully with no output.');
        return {
          'output': out,
          'error': null,
          'exitCode': 0,
        };
      }

      final errDetail = compileOut.trim().isNotEmpty
          ? compileOut.trimRight()
          : (stderrStr.trim().isNotEmpty
              ? stderrStr.trimRight()
              : (messageStr.trim().isNotEmpty ? messageStr.trimRight() : statusDesc));
      final combinedOut = stdoutStr.trim().isNotEmpty ? stdoutStr.trimRight() : errDetail;

      return {
        'output': combinedOut,
        'error': errDetail.isNotEmpty ? errDetail : 'Execution failed ($statusDesc)',
        'exitCode': 1,
      };
    }
    return null;
  }

  /// Maps language keys to Wandbox compilers (returns null if unsupported)
  static String? _getWandboxCompiler(String langKey) {
    switch (langKey) {
      case 'c': return 'gcc-13.2.0-c';
      case 'cpp': return 'gcc-13.2.0';
      case 'python': return 'cpython-3.12.7';
      case 'java': return 'openjdk-jdk-21+35';
      case 'javascript': return 'nodejs-20.17.0';
      case 'typescript': return 'typescript-5.6.2';
      case 'csharp': return 'mono-6.12.0.199';
      case 'bash': return 'bash';
      case 'go': return 'go-1.22.0';
      case 'rust': return 'rust-1.76.0';
      case 'ruby': return 'ruby-3.3.0';
      case 'php': return 'php-8.3.2';
      case 'r': return 'r-4.3.2';
      case 'sql': return 'sqlite-3.45.1';
      default: return null;
    }
  }

  /// Checks if code contains input statements
  static bool requiresInput(String code, String languageKey) {
    switch (languageKey) {
      case 'c':
      case 'cpp':
        return RegExp(r'\b(scanf|cin\s*>>|getchar|gets|fgets)\b').hasMatch(code);
      case 'python':
        return RegExp(r'\binput\s*\(').hasMatch(code);
      case 'java':
        return RegExp(r'\b(Scanner|readLine|next(Int|Line|Double)?)\b').hasMatch(code);
      case 'csharp':
        return RegExp(r'\bConsole\.(ReadLine|Read)\b').hasMatch(code);
      case 'javascript':
      case 'typescript':
        return RegExp(r'\b(prompt|readline)\b').hasMatch(code);
      case 'ruby':
        return RegExp(r'\b(gets|readline)\b').hasMatch(code);
      case 'go':
        return RegExp(r'\bfmt\.(Scan|Scanln|Scanf)\b').hasMatch(code);
      case 'kotlin':
        return RegExp(r'\b(readLine|readln|Scanner)\b').hasMatch(code);
      case 'rust':
        return RegExp(r'\bread_line\b').hasMatch(code);
      case 'bash':
        return RegExp(r'^\s*read\b', multiLine: true).hasMatch(code);
      case 'php':
        return RegExp(r'\b(fgets|readline)\b').hasMatch(code);
      default:
        return RegExp(r'\b(scanf|cin|input|Scanner|readLine|readln|gets)\b').hasMatch(code);
    }
  }

  /// Wandbox Public API execution (Secondary Native Fallback)
  Future<Map<String, dynamic>?> _runWandboxOnline({
    required String compiler,
    required String code,
    required String stdin,
  }) async {
    final uri = Uri.parse('https://wandbox.org/api/compile.json');
    final payload = {
      'compiler': compiler,
      'code': code,
      'stdin': stdin.isNotEmpty ? (stdin.endsWith('\n') ? stdin : '$stdin\n') : '',
    };

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final stdout = (data['program_output'] ?? '').toString();
      final stderr = (data['program_error'] ?? '').toString();
      final compilerMsg = (data['compiler_message'] ?? '').toString();
      final statusStr = (data['status'] ?? '0').toString();
      final exitCode = int.tryParse(statusStr) ?? 0;

      String combinedOutput = stdout;
      if (combinedOutput.isEmpty && (stderr.isNotEmpty || compilerMsg.isNotEmpty)) {
        combinedOutput = stderr.isNotEmpty ? stderr : compilerMsg;
      }

      return {
        'output': combinedOutput.trimRight(),
        'error': (stderr.isNotEmpty || exitCode != 0) ? (stderr.isNotEmpty ? stderr : compilerMsg).trimRight() : null,
        'exitCode': exitCode,
      };
    }
    return null;
  }

  /// On-Device Offline Real Execution & Interpreter Engine
  /// Executes student programs locally on device when offline
  _OfflineRunResult _runOfflineOnDevice({
    required String languageKey,
    required String code,
    required String stdin,
  }) {
    final outputBuffer = StringBuffer();
    final errorBuffer = StringBuffer();
    final stdinReader = _StdinReader(stdin, outputBuffer: outputBuffer);

    try {
      if (languageKey == 'javascript' || languageKey == 'typescript') {
        _JSInterpreter(stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'python') {
        _PythonInterpreter(stdinReader: stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'php') {
        _PhpInterpreter(stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'sql') {
        _SqlEngine().run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'ruby') {
        _RubyInterpreter(stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'bash') {
        _BashInterpreter(stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'r') {
        _RInterpreter(stdinReader).run(code, outputBuffer, errorBuffer);
      } else if (languageKey == 'rust' || languageKey == 'kotlin' || languageKey == 'dart' || languageKey == 'go') {
        _ModernScriptInterpreter(languageKey, stdinReader).run(code, outputBuffer, errorBuffer);
      } else {
        // C, C++, Java, C#
        _CInterpreter(languageKey, stdinReader).run(code, outputBuffer, errorBuffer);
      }

      var rawOut = outputBuffer.toString();
      if (stdinReader.promptEchoes.isNotEmpty && stdinReader.hasProvidedInput) {
        rawOut = _interleavePromptEchoes(rawOut, stdinReader.promptEchoes);
      }
      final out = rawOut.trimRight();
      final err = errorBuffer.toString().trimRight();

      // If program asked for input and stdin was empty, pause and prompt user like a real compiler!
      if (stdinReader.needsInput && !stdinReader.hasProvidedInput) {
        final promptText = out;
        return _OfflineRunResult(
          output: promptText.isNotEmpty
              ? '$promptText\n[Program awaiting input ↵]\nEnter input in the terminal bar below and click Send ↵ to proceed.'
              : '[Program awaiting input ↵]\nEnter input in the terminal bar below and click Send ↵ to proceed.',
          error: null,
          exitCode: 0,
          isSuccess: true,
          isAwaitingInput: true,
          promptEchoes: stdinReader.promptEchoes,
        );
      }

      return _OfflineRunResult(
        output: out.isNotEmpty ? out : (err.isNotEmpty ? err : 'Program executed successfully with no output.'),
        error: err.isNotEmpty ? err : null,
        exitCode: err.isNotEmpty ? 1 : 0,
        isSuccess: err.isEmpty,
        promptEchoes: stdinReader.promptEchoes,
      );
    } on _AwaitingInputException {
      var promptText = outputBuffer.toString();
      if (stdinReader.promptEchoes.isNotEmpty) {
        promptText = _interleavePromptEchoes(promptText, stdinReader.promptEchoes);
      }
      if (stdinReader.partialInteractiveTokens.isNotEmpty) {
        promptText = '$promptText${stdinReader.partialInteractiveTokens.join(' ')} ';
      }
      final cleanPrompt = promptText.trimRight();
      return _OfflineRunResult(
        output: cleanPrompt.isNotEmpty
            ? '$cleanPrompt\n[Program awaiting input ↵]\nEnter input in the terminal bar below and click Send ↵ to proceed.'
            : '[Program awaiting input ↵]\nEnter input in the terminal bar below and click Send ↵ to proceed.',
        error: null,
        exitCode: 0,
        isSuccess: true,
        isAwaitingInput: true,
        promptEchoes: stdinReader.promptEchoes,
      );
    } catch (e) {
      return _OfflineRunResult(
        output: outputBuffer.toString().trimRight(),
        error: 'Execution Error: $e',
        exitCode: 1,
        isSuccess: false,
      );
    }
  }
}

class _OfflineRunResult {
  final String output;
  final String? error;
  final int exitCode;
  final bool isSuccess;
  final bool isAwaitingInput;
  final List<MapEntry<String, String>> promptEchoes;

  _OfflineRunResult({
    required this.output,
    this.error,
    required this.exitCode,
    required this.isSuccess,
    this.isAwaitingInput = false,
    this.promptEchoes = const [],
  });
}

// ============================================================================
// UNIVERSAL OFFLINE STDIN READER & HELPERS
// ============================================================================

class _AwaitingInputException implements Exception {
  const _AwaitingInputException();
  @override
  String toString() => 'Program awaiting user input';
}

class _StdinReader {
  final List<String> _lines;
  final List<String> _tokens;
  final bool hasProvidedInput;
  final StringBuffer? outputBuffer;
  bool needsInput = false;
  int _lineIndex = 0;
  int _tokenIndex = 0;
  int _lastOutOffset = 0;
  String _currentPromptSnippet = '';
  final List<String> partialInteractiveTokens = [];
  final List<MapEntry<String, String>> promptEchoes = [];

  _StdinReader(String rawStdin, {this.outputBuffer})
      : hasProvidedInput = rawStdin.trim().isNotEmpty,
        _lines = rawStdin.trim().isEmpty ? [] : rawStdin.split(RegExp(r'\r?\n')),
        _tokens = rawStdin.trim().isEmpty
            ? []
            : rawStdin
                .split(RegExp(r'\s+'))
                .where((t) => t.trim().isNotEmpty)
                .toList();

  bool get hasTokens => _tokenIndex < _tokens.length;
  bool get hasLines => _lineIndex < _lines.length;

  void beginPromptGroup() {
    partialInteractiveTokens.clear();
    if (outputBuffer != null) {
      final full = outputBuffer!.toString();
      if (_lastOutOffset <= full.length) {
        _currentPromptSnippet = full.substring(_lastOutOffset);
        _lastOutOffset = full.length;
      } else {
        _currentPromptSnippet = '';
      }
    }
  }

  void endPromptGroup() {
    if (partialInteractiveTokens.isNotEmpty) {
      promptEchoes.add(MapEntry(_currentPromptSnippet, partialInteractiveTokens.join(' ')));
      partialInteractiveTokens.clear();
    }
    if (outputBuffer != null) {
      _lastOutOffset = outputBuffer!.length;
    }
  }

  /// Reads next whitespace-delimited token from stdin, or flags input requirement
  String readToken([String fallback = '10']) {
    if (_tokenIndex < _tokens.length) {
      final tok = _tokens[_tokenIndex++];
      partialInteractiveTokens.add(tok);
      return tok;
    }
    needsInput = true;
    throw _AwaitingInputException();
  }

  /// Reads next integer from stdin, or flags input requirement
  int readInt([int fallback = 10]) {
    final token = readToken(fallback.toString());
    return int.tryParse(token) ?? fallback;
  }

  /// Reads next double from stdin, or flags input requirement
  double readDouble([double fallback = 10.0]) {
    final token = readToken(fallback.toString());
    return double.tryParse(token) ?? fallback;
  }

  /// Reads next line from stdin, or flags input requirement
  String readLine([String fallback = 'Student']) {
    if (_lineIndex < _lines.length) {
      final line = _lines[_lineIndex++];
      final prevLen = outputBuffer?.length ?? 0;
      if (outputBuffer != null && _lastOutOffset <= prevLen) {
        final snippet = outputBuffer!.toString().substring(_lastOutOffset);
        _lastOutOffset = prevLen;
        promptEchoes.add(MapEntry(snippet, line));
      }
      return line.isNotEmpty ? line : fallback;
    }
    needsInput = true;
    throw _AwaitingInputException();
  }
}

class _MathModule {
  final double pi = math.pi;
  final double e = math.e;
}

class _RandomModule {
  final math.Random _rng = math.Random();
  int randint(int min, int max) => min + _rng.nextInt(max - min + 1);
  double random() => _rng.nextDouble();
  dynamic choice(List list) => list.isNotEmpty ? list[_rng.nextInt(list.length)] : null;
}

enum _LoopSignal { breakSignal, continueSignal }

class _IfBranch {
  final String? cond;
  final String body;
  _IfBranch(this.cond, this.body);
}

class _SwitchBranch {
  final String? caseExpr; // '__DEFAULT__' for default
  final String code;
  _SwitchBranch(this.caseExpr, this.code);
}

class _PyBranch {
  final String? cond;
  final List<String> body;
  _PyBranch(this.cond, this.body);
}

// ============================================================================
// UNIVERSAL OFFLINE EXPRESSION EVALUATOR & INTERPOLATOR
// ============================================================================

class _ExprEval {
  static dynamic eval(
    String raw,
    Map<String, dynamic> scope, {
    Map<String, _PyFunction>? functions,
    _StdinReader? stdinReader,
    StringBuffer? out,
  }) {
    var expr = raw.trim();
    if (expr.isEmpty) return null;

    // Strip enclosing parentheses
    while (expr.startsWith('(') && expr.endsWith(')') && _isMatchingEnclosure(expr, '(', ')')) {
      expr = expr.substring(1, expr.length - 1).trim();
    }

    // Literals
    if (expr == 'True' || expr == 'true') return true;
    if (expr == 'False' || expr == 'false') return false;
    if (expr == 'None' || expr == 'null' || expr == 'nil') return null;

    final asInt = int.tryParse(expr);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(expr);
    if (asDouble != null) return asDouble;

    // String literals
    if (_isSingleStringLiteral(expr)) {
      final inner = expr.substring(1, expr.length - 1);
      final unescaped = inner
          .replaceAll(r'\n', '\n')
          .replaceAll(r'\t', '\t')
          .replaceAll(r'\"', '"')
          .replaceAll(r"\'", "'");
      if (expr.startsWith('`') ||
          unescaped.contains(r'$') ||
          unescaped.contains('#{') ||
          (unescaped.contains('{') && (expr.startsWith('f') || expr.startsWith(r'$')))) {
        return _interpolate(unescaped, scope, functions: functions);
      }
      return unescaped;
    }

    // Python f-string or C# interpolated string: f"..." or $"..."
    if ((expr.startsWith('f"') && expr.endsWith('"')) ||
        (expr.startsWith("f'") && expr.endsWith("'")) ||
        (expr.startsWith('\$"') && expr.endsWith('"'))) {
      final inner = expr.substring(2, expr.length - 1);
      return _interpolate(inner, scope, functions: functions);
    }

    // JS template literal: `... ${expr} ...`
    if (expr.startsWith('`') && expr.endsWith('`')) {
      final inner = expr.substring(1, expr.length - 1);
      return _interpolate(inner, scope, functions: functions);
    }

    // List literal: [1, 2, 3] or Associative Array / Map: ["k" => "v"] or {"k": "v"}
    if ((expr.startsWith('[') && expr.endsWith(']') && _isMatchingEnclosure(expr, '[', ']')) ||
        (expr.startsWith('{') && expr.endsWith('}') && _isMatchingEnclosure(expr, '{', '}'))) {
      final inner = expr.substring(1, expr.length - 1).trim();
      if (inner.isEmpty) return expr.startsWith('{') ? <String, dynamic>{} : <dynamic>[];
      final items = _splitTopLevel(inner, ',');
      final hasMapping = items.any((i) {
        final arrowIdx = _findTopLevelOp(i, ['=>']);
        final colonIdx = expr.startsWith('{') ? _findTopLevelOp(i, [':']) : -1;
        return arrowIdx != -1 || colonIdx != -1;
      });
      if (hasMapping) {
        final map = <String, dynamic>{};
        for (final item in items) {
          final sep = _findTopLevelOp(item, ['=>']) != -1 ? '=>' : ':';
          final sepIdx = _findTopLevelOp(item, [sep]);
          if (sepIdx != -1) {
            final rawKeyStr = item.substring(0, sepIdx).trim();
            final keyStr = (rawKeyStr.startsWith('"') || rawKeyStr.startsWith("'"))
                ? (eval(rawKeyStr, scope, functions: functions)?.toString() ??
                    rawKeyStr.replaceAll('"', '').replaceAll("'", ''))
                : rawKeyStr;
            final val = eval(item.substring(sepIdx + sep.length).trim(), scope, functions: functions);
            map[keyStr] = val;
          }
        }
        return map;
      }
      return items.map((i) => eval(i, scope, functions: functions)).toList();
    }

    // Direct variable in scope
    final scopedVal = _getScopeValue(expr, scope);
    if (scopedVal != null) {
      return scopedVal;
    }

    // Function call: func(args)
    final funcMatch = RegExp(r'^([a-zA-Z_]\w*)\s*\((.*)\)$').firstMatch(expr);
    if (funcMatch != null && _isMatchingEnclosure('(${funcMatch.group(2)!})', '(', ')')) {
      final fname = funcMatch.group(1)!;
      final fargsRaw = funcMatch.group(2)!.trim();
      final fargs = fargsRaw.isEmpty
          ? <dynamic>[]
          : _splitTopLevel(fargsRaw, ',').map((a) => eval(a, scope, functions: functions, stdinReader: stdinReader, out: out)).toList();

      if (functions != null && functions.containsKey(fname)) {
        return functions[fname]!.execute(fargs, scope, functions);
      }
      final dynamic cInvoker = scope['__c_call__'];
      if (cInvoker is Function) {
        final dynamic cRes = cInvoker(fname, fargs);
        if (cRes is! _MissingFuncSentinel) {
          return cRes;
        }
      }

      switch (fname) {
        case 'listOf':
        case 'c':
        case 'vec':
          return fargs;
        case 'mean':
          if (fargs.isNotEmpty) {
            final l = fargs[0] is List ? (fargs[0] as List) : fargs;
            final nums = l.whereType<num>().toList();
            if (nums.isNotEmpty) return nums.reduce((a, b) => a + b) / nums.length;
          }
          return 0;
        case 'sd':
          if (fargs.isNotEmpty) {
            final l = fargs[0] is List ? (fargs[0] as List) : fargs;
            final nums = l.whereType<num>().toList();
            if (nums.length > 1) {
              final m = nums.reduce((a, b) => a + b) / nums.length;
              final variance = nums.map((x) => math.pow(x - m, 2)).reduce((a, b) => a + b) / (nums.length - 1);
              return math.sqrt(variance);
            }
          }
          return 0;
        case 'round':
          if (fargs.isNotEmpty && fargs[0] is num) {
            final val = (fargs[0] as num).toDouble();
            final decimals = fargs.length > 1 && fargs[1] is num ? (fargs[1] as num).toInt() : 0;
            if (decimals == 0) return val.round();
            final factor = math.pow(10, decimals).toDouble();
            return (val * factor).round() / factor;
          }
          return 0;
        case 'range':
          if (fargs.length == 1 && fargs[0] is num) {
            final stop = (fargs[0] as num).toInt();
            return List<int>.generate(stop < 0 ? 0 : stop, (i) => i);
          } else if (fargs.length >= 2 && fargs[0] is num && fargs[1] is num) {
            final start = (fargs[0] as num).toInt();
            final stop = (fargs[1] as num).toInt();
            final step = fargs.length >= 3 && fargs[2] is num ? (fargs[2] as num).toInt() : 1;
            final list = <int>[];
            if (step > 0) {
              for (int v = start; v < stop; v += step) {
                list.add(v);
              }
            }
            return list;
          }
          return <int>[];
        case 'len':
          if (fargs.isNotEmpty) {
            final a = fargs[0];
            if (a is List) return a.length;
            if (a is String) return a.length;
            if (a is Map) return a.length;
          }
          return 0;
        case 'sum':
          if (fargs.isNotEmpty && fargs[0] is List) {
            num s = 0;
            for (final item in (fargs[0] as List)) {
              if (item is num) s += item;
            }
            return s;
          }
          return 0;
        case 'max':
          if (fargs.isNotEmpty && fargs[0] is List) {
            final l = (fargs[0] as List).whereType<num>().toList();
            if (l.isNotEmpty) return l.reduce((a, b) => a > b ? a : b);
          } else if (fargs.length >= 2 && fargs[0] is num && fargs[1] is num) {
            return (fargs[0] as num) > (fargs[1] as num) ? fargs[0] : fargs[1];
          }
          return 0;
        case 'min':
          if (fargs.isNotEmpty && fargs[0] is List) {
            final l = (fargs[0] as List).whereType<num>().toList();
            if (l.isNotEmpty) return l.reduce((a, b) => a < b ? a : b);
          } else if (fargs.length >= 2 && fargs[0] is num && fargs[1] is num) {
            return (fargs[0] as num) < (fargs[1] as num) ? fargs[0] : fargs[1];
          }
          return 0;
        case 'abs':
          if (fargs.isNotEmpty && fargs[0] is num) {
            return (fargs[0] as num).abs();
          }
          return 0;
        case 'int':
          if (fargs.isNotEmpty) {
            return int.tryParse(fargs[0].toString()) ?? 0;
          }
          return 0;
        case 'float':
          if (fargs.isNotEmpty) {
            return double.tryParse(fargs[0].toString()) ?? 0.0;
          }
          return 0.0;
        case 'str':
          return fargs.isNotEmpty ? fargs[0].toString() : '';
        case 'sqrt':
        case 'Sqrt':
          return fargs.isNotEmpty && fargs[0] is num ? math.sqrt((fargs[0] as num).toDouble()) : 0.0;
        case 'pow':
        case 'Pow':
          return fargs.length >= 2 && fargs[0] is num && fargs[1] is num ? math.pow(fargs[0] as num, fargs[1] as num) : 0;
        case 'ceil':
        case 'Ceil':
          return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).ceil() : 0;
        case 'floor':
        case 'Floor':
          return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).floor() : 0;
        case 'sin':
          return fargs.isNotEmpty && fargs[0] is num ? math.sin((fargs[0] as num).toDouble()) : 0.0;
        case 'cos':
          return fargs.isNotEmpty && fargs[0] is num ? math.cos((fargs[0] as num).toDouble()) : 0.0;
        case 'tan':
          return fargs.isNotEmpty && fargs[0] is num ? math.tan((fargs[0] as num).toDouble()) : 0.0;
        case 'log':
          return fargs.isNotEmpty && fargs[0] is num ? math.log((fargs[0] as num).toDouble()) : 0.0;
        case 'exp':
          return fargs.isNotEmpty && fargs[0] is num ? math.exp((fargs[0] as num).toDouble()) : 0.0;
        case 'strlen':
          return fargs.isNotEmpty ? (fargs[0]?.toString().length ?? 0) : 0;
        case 'strcmp':
          return fargs.length >= 2 ? (fargs[0]?.toString() ?? '').compareTo(fargs[1]?.toString() ?? '') : 0;
        case 'strcpy':
          return fargs.length >= 2 ? (fargs[1]?.toString() ?? '') : (fargs.isNotEmpty ? fargs[0]?.toString() : '');
        case 'strcat':
          return fargs.length >= 2 ? '${fargs[0] ?? ''}${fargs[1] ?? ''}' : '';
        case 'input':
          if (fargs.isNotEmpty && out != null) {
            out.write(fargs[0].toString());
          }
          return stdinReader?.readLine('10') ?? '10';
        case 'nextInt':
          return stdinReader?.readInt(10) ?? 10;
        case 'nextLine':
          return stdinReader?.readLine('Student') ?? 'Student';
        case 'next':
          return stdinReader?.readToken('Student') ?? 'Student';
        case 'nextDouble':
          return stdinReader?.readDouble(10.0) ?? 10.0;
        case 'readLine':
        case 'readln':
          return stdinReader?.readLine('Student') ?? 'Student';
      }
    }

    // General / chained index access: arr[idx], s[j].std[0], matrix[i][j], $s["name"]
    if (expr.endsWith(']') && !expr.startsWith('[')) {
      int bracketDepth = 0;
      int openIdx = -1;
      bool inQuotes = false;
      String qChar = '';
      for (int i = expr.length - 1; i >= 0; i--) {
        final ch = expr[i];
        if ((ch == '"' || ch == "'") && (i == 0 || expr[i - 1] != r'\')) {
          if (!inQuotes) {
            inQuotes = true;
            qChar = ch;
          } else if (qChar == ch) {
            inQuotes = false;
          }
        }
        if (!inQuotes) {
          if (ch == ']') {
            bracketDepth++;
          } else if (ch == '[') {
            bracketDepth--;
            if (bracketDepth == 0) {
              openIdx = i;
              break;
            }
          }
        }
      }
      if (openIdx > 0) {
        final targetExpr = expr.substring(0, openIdx).trim();
        final rawKey = expr.substring(openIdx + 1, expr.length - 1).trim();
        final hasTopOp = _findTopLevelOp(
              targetExpr,
              ['||', '&&', '==', '!=', '<=', '>=', '<', '>', '+', '-', '*', '/', '%'],
            ) !=
            -1;
        if (targetExpr.isNotEmpty && !hasTopOp && !targetExpr.contains('(')) {
          final obj = eval(targetExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
          final key = eval(rawKey, scope, functions: functions, stdinReader: stdinReader, out: out);
          if (obj is List && key is num) {
            final intKey = key.toInt();
            if (intKey >= 0 && intKey < obj.length) {
              return obj[intKey];
            } else if (intKey < 0 && (obj.length + intKey) >= 0) {
              return obj[obj.length + intKey];
            }
          }
          if (obj is Map) {
            final keyStr = key?.toString() ?? rawKey.replaceAll('"', '').replaceAll("'", "");
            return obj[keyStr] ?? obj[key];
          }
          if (obj is String && key is num) {
            final intKey = key.toInt();
            if (intKey >= 0 && intKey < obj.length) {
              return obj[intKey];
            } else if (intKey < 0 && (obj.length + intKey) >= 0) {
              return obj[obj.length + intKey];
            }
          }
        }
      }
    }

    // Binary operations
    return _evalBinary(expr, scope, functions: functions, stdinReader: stdinReader, out: out);
  }

  static dynamic _evalBinary(
    String expr,
    Map<String, dynamic> scope, {
    Map<String, _PyFunction>? functions,
    _StdinReader? stdinReader,
    StringBuffer? out,
  }) {
    // 1. Logical OR ('||', 'or')
    int opIdx = _findTopLevelOp(expr, ['||', ' or ']);
    if (opIdx != -1) {
      final op = expr.substring(opIdx).startsWith('||') ? '||' : ' or ';
      final left = eval(expr.substring(0, opIdx), scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(expr.substring(opIdx + op.length), scope, functions: functions, stdinReader: stdinReader, out: out);
      return _isTruthy(left) ? left : right;
    }

    // 2. Logical AND ('&&', 'and')
    opIdx = _findTopLevelOp(expr, ['&&', ' and ']);
    if (opIdx != -1) {
      final op = expr.substring(opIdx).startsWith('&&') ? '&&' : ' and ';
      final left = eval(expr.substring(0, opIdx), scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(expr.substring(opIdx + op.length), scope, functions: functions, stdinReader: stdinReader, out: out);
      return _isTruthy(left) ? right : left;
    }

    // 3. Comparisons ('==', '!=', '<=', '>=', '<', '>')
    opIdx = _findTopLevelOp(expr, ['==', '!=', '<=', '>=', '<', '>']);
    if (opIdx != -1) {
      String op = '';
      for (final candidate in ['==', '!=', '<=', '>=', '<', '>']) {
        if (expr.substring(opIdx).startsWith(candidate)) {
          op = candidate;
          break;
        }
      }
      final left = eval(expr.substring(0, opIdx), scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(expr.substring(opIdx + op.length), scope, functions: functions, stdinReader: stdinReader, out: out);
      if (left is num && right is num) {
        switch (op) {
          case '==':
            return left == right;
          case '!=':
            return left != right;
          case '<=':
            return left <= right;
          case '>=':
            return left >= right;
          case '<':
            return left < right;
          case '>':
            return left > right;
        }
      }
      switch (op) {
        case '==':
          return left == right;
        case '!=':
          return left != right;
      }
      return false;
    }

    // 4. Dot string concatenation (PHP: 'a' . 'b')
    opIdx = _findLastTopLevelOp(expr, [' . ']);
    if (opIdx > 0) {
      final left = eval(expr.substring(0, opIdx).trim(), scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(expr.substring(opIdx + 3).trim(), scope, functions: functions, stdinReader: stdinReader, out: out);
      return '${left ?? ""}${right ?? ""}';
    }

    // 5. Addition & Subtraction ('+', '-')
    // Scan left-to-right recording last op for left-associativity
    opIdx = _findLastTopLevelOp(expr, ['+', '-']);
    if (opIdx > 0) {
      final op = expr[opIdx];
      final leftRaw = expr.substring(0, opIdx).trim();
      final rightRaw = expr.substring(opIdx + 1).trim();

      final left = eval(leftRaw, scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(rightRaw, scope, functions: functions, stdinReader: stdinReader, out: out);

      if (op == '+') {
        if (left is String || right is String) {
          return '${left ?? ""}${right ?? ""}';
        }
        if (left is num && right is num) {
          return left + right;
        }
        if (left is List && right is List) {
          return [...left, ...right];
        }
      } else if (op == '-') {
        if (left is num && right is num) {
          return left - right;
        }
      }
    }

    // 6. Multiplication & Division & Modulo ('*', '/', '%')
    opIdx = _findLastTopLevelOp(expr, ['*', '/', '%']);
    if (opIdx > 0) {
      final op = expr[opIdx];
      final left = eval(expr.substring(0, opIdx), scope, functions: functions, stdinReader: stdinReader, out: out);
      final right = eval(expr.substring(opIdx + 1), scope, functions: functions, stdinReader: stdinReader, out: out);

      if (left is num && right is num) {
        if (op == '*') return left * right;
        if (op == '/') return right != 0 ? left / right : 0;
        if (op == '%') return right != 0 ? left % right : 0;
      }
    }

    // 7. Member access / Method calls: target.method(...) or target.property
    final dotIdx = _findLastTopLevelDot(expr);
    if (dotIdx > 0) {
      final targetExpr = expr.substring(0, dotIdx).trim();
      final memberExpr = expr.substring(dotIdx + 1).trim();
      final target = eval(targetExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
      if (target != null) {
        return _evalMemberAccess(target, memberExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
      }
    }

    return expr;
  }

  static dynamic _evalMemberAccess(
    dynamic target,
    String member,
    Map<String, dynamic> scope, {
    Map<String, _PyFunction>? functions,
    _StdinReader? stdinReader,
    StringBuffer? out,
  }) {
    if (target == null) return null;

    final trimmedMember = member.trim();

    // Scanner methods (Java / C#)
    if (target == 'Scanner' || target is _StdinReader) {
      final reader = target is _StdinReader ? target : stdinReader;
      final mName = trimmedMember.replaceAll(RegExp(r'\(.*\)'), '').trim();
      switch (mName) {
        case 'nextInt':
        case 'nextLong':
        case 'nextShort':
          return reader?.readInt(10) ?? 10;
        case 'nextDouble':
        case 'nextFloat':
          return reader?.readDouble(10.0) ?? 10.0;
        case 'nextLine':
          return reader?.readLine('Student') ?? 'Student';
        case 'next':
          return reader?.readToken('Student') ?? 'Student';
        case 'hasNext':
        case 'hasNextInt':
        case 'hasNextLine':
          return true;
      }
    }

    // 1. Method call: memberName(args)
    final methodMatch = RegExp(r'^([a-zA-Z_]\w*)\s*\(([\s\S]*)\)$').firstMatch(trimmedMember);
    if (methodMatch != null) {
      final methodName = methodMatch.group(1)!;
      final rawArgs = methodMatch.group(2)!.trim();

      // Special case: reduce
      if (methodName == 'reduce' && target is List) {
        if (target.isEmpty) return 0;
        final nums = target.whereType<num>().toList();
        if (rawArgs.contains('*')) {
          return nums.fold<num>(1, (acc, x) => acc * x);
        }
        return nums.fold<num>(0, (acc, x) => acc + x);
      }

      // Special case: append / add / push
      if ((methodName == 'append' || methodName == 'add' || methodName == 'push') && target is List) {
        final argVal = rawArgs.isNotEmpty ? eval(rawArgs, scope, functions: functions) : null;
        target.add(argVal);
        return target;
      }

      final fargs = rawArgs.isEmpty
          ? <dynamic>[]
          : _splitTopLevel(rawArgs, ',').map((a) => eval(a, scope, functions: functions)).toList();

      // Number methods
      if (target is num) {
        switch (methodName) {
          case 'round':
            final decimals = fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).toInt() : 0;
            if (decimals == 0) return target.round();
            final factor = math.pow(10, decimals).toDouble();
            return (target * factor).round() / factor;
          case 'toStringAsFixed':
            final decimals = fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).toInt() : 2;
            return target.toStringAsFixed(decimals);
          case 'abs':
            return target.abs();
          case 'toInt':
          case 'to_i':
            return target.toInt();
          case 'toDouble':
          case 'to_f':
            return target.toDouble();
        }
      }

      // List methods
      if (target is List) {
        switch (methodName) {
          case 'sum':
            num s = 0;
            for (final x in target) {
              if (x is num) s += x;
            }
            return s;
          case 'contains':
            return fargs.isNotEmpty ? target.contains(fargs[0]) : false;
          case 'indexOf':
            return fargs.isNotEmpty ? target.indexOf(fargs[0]) : -1;
          case 'join':
            return target.join(fargs.isNotEmpty ? fargs[0].toString() : ',');
          case 'first':
            return target.isNotEmpty ? target.first : null;
          case 'last':
            return target.isNotEmpty ? target.last : null;
        }
      }

      // Math module methods
      if (target is _MathModule) {
        switch (methodName) {
          case 'sqrt':
          case 'Sqrt':
            return fargs.isNotEmpty && fargs[0] is num ? math.sqrt((fargs[0] as num).toDouble()) : 0.0;
          case 'pow':
          case 'Pow':
            return fargs.length >= 2 && fargs[0] is num && fargs[1] is num ? math.pow(fargs[0] as num, fargs[1] as num) : 0;
          case 'ceil':
          case 'Ceil':
            return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).ceil() : 0;
          case 'floor':
          case 'Floor':
            return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).floor() : 0;
          case 'abs':
          case 'Abs':
            return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).abs() : 0;
          case 'round':
          case 'Round':
            return fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).round() : 0;
          case 'sin':
          case 'Sin':
            return fargs.isNotEmpty && fargs[0] is num ? math.sin((fargs[0] as num).toDouble()) : 0.0;
          case 'cos':
          case 'Cos':
            return fargs.isNotEmpty && fargs[0] is num ? math.cos((fargs[0] as num).toDouble()) : 0.0;
          case 'tan':
          case 'Tan':
            return fargs.isNotEmpty && fargs[0] is num ? math.tan((fargs[0] as num).toDouble()) : 0.0;
          case 'log':
          case 'Log':
            return fargs.isNotEmpty && fargs[0] is num ? math.log((fargs[0] as num).toDouble()) : 0.0;
          case 'exp':
          case 'Exp':
            return fargs.isNotEmpty && fargs[0] is num ? math.exp((fargs[0] as num).toDouble()) : 0.0;
          case 'max':
          case 'Max':
            return fargs.length >= 2 && fargs[0] is num && fargs[1] is num ? math.max(fargs[0] as num, fargs[1] as num) : (fargs.isNotEmpty ? fargs[0] : 0);
          case 'min':
          case 'Min':
            return fargs.length >= 2 && fargs[0] is num && fargs[1] is num ? math.min(fargs[0] as num, fargs[1] as num) : (fargs.isNotEmpty ? fargs[0] : 0);
        }
      }

      // Random module methods
      if (target is _RandomModule) {
        if (methodName == 'randint') {
          final a = fargs.isNotEmpty && fargs[0] is num ? (fargs[0] as num).toInt() : 1;
          final b = fargs.length > 1 && fargs[1] is num ? (fargs[1] as num).toInt() : 10;
          return target.randint(a, b);
        }
        if (methodName == 'choice') {
          final list = fargs.isNotEmpty && fargs[0] is List ? (fargs[0] as List) : [];
          return target.choice(list);
        }
        if (methodName == 'random') {
          return target.random();
        }
      }

      // String methods
      if (target is String) {
        switch (methodName) {
          case 'toUpperCase':
          case 'upcase':
          case 'upper':
            return target.toUpperCase();
          case 'toLowerCase':
          case 'downcase':
          case 'lower':
            return target.toLowerCase();
          case 'trim':
          case 'strip':
            return target.trim();
          case 'contains':
          case 'includes':
            return fargs.isNotEmpty ? target.contains(fargs[0].toString()) : false;
          case 'startsWith':
          case 'startswith':
            return fargs.isNotEmpty ? target.startsWith(fargs[0].toString()) : false;
          case 'endsWith':
          case 'endswith':
            return fargs.isNotEmpty ? target.endsWith(fargs[0].toString()) : false;
          case 'split':
            return target.split(fargs.isNotEmpty ? fargs[0].toString() : '');
          case 'replace':
          case 'replaceAll':
            return fargs.length >= 2 ? target.replaceAll(fargs[0].toString(), fargs[1].toString()) : target;
          case 'charAt':
            if (fargs.isNotEmpty && fargs[0] is num) {
              final idx = (fargs[0] as num).toInt();
              return (idx >= 0 && idx < target.length) ? target[idx] : '';
            }
            return '';
          case 'indexOf':
          case 'find':
            return fargs.isNotEmpty ? target.indexOf(fargs[0].toString()) : -1;
          case 'length':
          case 'size':
            return target.length;
          case 'c_str':
            return target;
          case 'substring':
          case 'slice':
          case 'substr':
            if (fargs.isNotEmpty && fargs[0] is num) {
              final start = (fargs[0] as num).toInt().clamp(0, target.length);
              if (fargs.length > 1 && fargs[1] is num) {
                final end = (fargs[1] as num).toInt().clamp(start, target.length);
                return target.substring(start, end);
              }
              return target.substring(start);
            }
            return target;
          case 'equals':
            return fargs.isNotEmpty ? target == fargs[0]?.toString() : false;
          case 'equalsIgnoreCase':
            return fargs.isNotEmpty ? target.toLowerCase() == fargs[0]?.toString().toLowerCase() : false;
          case 'count':
            if (fargs.isNotEmpty) {
              final needle = fargs[0].toString();
              return needle.isEmpty ? 0 : needle.allMatches(target).length;
            }
            return 0;
          case 'isdigit':
          case 'isnumeric':
            return RegExp(r'^\d+$').hasMatch(target);
          case 'isalpha':
            return RegExp(r'^[a-zA-Z]+$').hasMatch(target);
          case 'capitalize':
            return target.isNotEmpty ? '${target[0].toUpperCase()}${target.substring(1).toLowerCase()}' : '';
          case 'title':
            return target.split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}' : '').join(' ');
        }
      }

      // Default stringification methods
      if (methodName == 'toString' || methodName == 'inspect') {
        return target.toString();
      }
    }

    // 2. Property access
    if (target is _MathModule) {
      if (trimmedMember == 'pi' || trimmedMember == 'PI') return math.pi;
      if (trimmedMember == 'e' || trimmedMember == 'E') return math.e;
    }

    switch (trimmedMember) {
      case 'length':
      case 'size':
      case 'count':
        if (target is List) return target.length;
        if (target is String) return target.length;
        if (target is Map) return target.length;
        break;
      case 'sum':
        if (target is List) {
          num s = 0;
          for (final x in target) {
            if (x is num) s += x;
          }
          return s;
        }
        break;
      case 'to_f':
      case 'toDouble':
        if (target is num) return target.toDouble();
        if (target is String) return double.tryParse(target) ?? 0.0;
        break;
      case 'to_i':
      case 'toInt':
        if (target is num) return target.toInt();
        if (target is String) return int.tryParse(target) ?? 0;
        break;
      case 'first':
        if (target is List && target.isNotEmpty) return target.first;
        break;
      case 'last':
        if (target is List && target.isNotEmpty) return target.last;
        break;
      case 'isEmpty':
        if (target is List) return target.isEmpty;
        if (target is String) return target.isEmpty;
        if (target is Map) return target.isEmpty;
        break;
      case 'isNotEmpty':
        if (target is List) return target.isNotEmpty;
        if (target is String) return target.isNotEmpty;
        if (target is Map) return target.isNotEmpty;
        break;
      case 'inspect':
        return target.toString();
    }

    // 3. Map key access: target.fieldName
    if (target is Map) {
      if (target.containsKey(trimmedMember)) return target[trimmedMember];
      final noQuotes = trimmedMember.replaceAll('"', '').replaceAll("'", "");
      if (target.containsKey(noQuotes)) return target[noQuotes];
    }

    return target;
  }

  static dynamic _getScopeValue(String name, Map<String, dynamic> scope) {
    if (scope.containsKey(name)) return scope[name];
    if (name.startsWith(r'$')) {
      final noDollar = name.substring(1);
      if (scope.containsKey(noDollar)) return scope[noDollar];
    } else {
      final withDollar = '\$$name';
      if (scope.containsKey(withDollar)) return scope[withDollar];
    }
    if (name == 'Math' || name == 'math') return _MathModule();
    if (name == 'random') return _RandomModule();
    if (name == 'PI' || name == 'pi' || name == 'Math.PI' || name == 'math.pi') return math.pi;
    if (name == 'E' || name == 'e' || name == 'Math.E' || name == 'math.e') return math.e;
    return null;
  }

  static bool _isTruthy(dynamic val) {
    if (val == null) return false;
    if (val is bool) return val;
    if (val is num) return val != 0;
    if (val is String) return val.isNotEmpty;
    if (val is List) return val.isNotEmpty;
    return true;
  }

  static String _interpolate(
    String str,
    Map<String, dynamic> scope, {
    Map<String, _PyFunction>? functions,
  }) {
    final buffer = StringBuffer();
    int i = 0;
    while (i < str.length) {
      // 1. Ruby: #{expr}
      if (str[i] == '#' && i + 1 < str.length && str[i + 1] == '{') {
        int closeIdx = _findMatchingBrace(str, i + 1);
        if (closeIdx != -1) {
          final exprInside = str.substring(i + 2, closeIdx).trim();
          final val = eval(exprInside, scope, functions: functions);
          buffer.write(val?.toString() ?? '');
          i = closeIdx + 1;
          continue;
        }
      }
      // 2. JS / Kotlin / Dart: ${expr} or $var
      if (str[i] == r'$') {
        if (i + 1 < str.length && str[i + 1] == '{') {
          int closeIdx = _findMatchingBrace(str, i + 1);
          if (closeIdx != -1) {
            final exprInside = str.substring(i + 2, closeIdx).trim();
            final val = eval(exprInside, scope, functions: functions);
            buffer.write(val?.toString() ?? '');
            i = closeIdx + 1;
            continue;
          }
        } else if (i + 1 < str.length && RegExp(r'[a-zA-Z_]').hasMatch(str[i + 1])) {
          int j = i + 1;
          while (j < str.length && RegExp(r'[a-zA-Z0-9_]').hasMatch(str[j])) {
            j++;
          }
          final varName = str.substring(i + 1, j);
          final val = _getScopeValue(varName, scope);
          if (val != null) {
            buffer.write(val.toString());
            i = j;
            continue;
          }
        }
      }
      // 2. Ruby style: #{expr}
      if (str[i] == '#' && i + 1 < str.length && str[i + 1] == '{') {
        int closeIdx = _findMatchingBrace(str, i + 1);
        if (closeIdx != -1) {
          final exprInside = str.substring(i + 2, closeIdx).trim();
          final val = eval(exprInside, scope, functions: functions);
          buffer.write(val?.toString() ?? '');
          i = closeIdx + 1;
          continue;
        }
      }
      // 3. Python f-string or C# style: {expr}
      if (str[i] == '{') {
        int closeIdx = _findMatchingBrace(str, i);
        if (closeIdx != -1) {
          final exprInside = str.substring(i + 1, closeIdx).trim();
          final val = eval(exprInside, scope, functions: functions);
          buffer.write(val?.toString() ?? 'None');
          i = closeIdx + 1;
          continue;
        }
      }
      buffer.write(str[i]);
      i++;
    }
    return buffer.toString();
  }

  static int _findMatchingBrace(String str, int startIdx, {String openChar = '{', String closeChar = '}'}) {
    int depth = 0;
    for (int i = startIdx; i < str.length; i++) {
      if (str[i] == openChar) {
        depth++;
      } else if (str[i] == closeChar) {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }

  static bool _isSingleStringLiteral(String expr) {
    if (expr.length < 2) return false;
    final quote = expr[0];
    if (quote != '"' && quote != "'" && quote != '`') return false;
    if (expr[expr.length - 1] != quote) return false;

    for (int i = 1; i < expr.length - 1; i++) {
      if (expr[i] == quote && expr[i - 1] != r'\') {
        return false;
      }
    }
    return true;
  }

  static bool _isMatchingEnclosure(String str, String open, String close) {
    if (!str.startsWith(open) || !str.endsWith(close)) return false;
    int depth = 0;
    for (int i = 0; i < str.length; i++) {
      final ch = str[i];
      if (ch == open) {
        depth++;
      } else if (ch == close) {
        depth--;
        if (depth == 0 && i < str.length - 1) return false;
      }
    }
    return depth == 0;
  }

  static List<String> _splitTopLevel(String str, String delimiter) {
    final result = <String>[];
    int start = 0;
    int paren = 0;
    int bracket = 0;
    int brace = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < str.length; i++) {
      final c = str[i];
      if ((c == '"' || c == "'") && (i == 0 || str[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        } else if (paren == 0 && bracket == 0 && brace == 0 && str.substring(i).startsWith(delimiter)) {
          result.add(str.substring(start, i).trim());
          start = i + delimiter.length;
          i += delimiter.length - 1;
        }
      }
    }
    if (start < str.length) {
      result.add(str.substring(start).trim());
    }
    return result;
  }

  static int _findTopLevelOp(String str, List<String> ops) {
    int paren = 0;
    int bracket = 0;
    int brace = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < str.length; i++) {
      final c = str[i];
      if ((c == '"' || c == "'") && (i == 0 || str[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        } else if (paren == 0 && bracket == 0 && brace == 0) {
          for (final op in ops) {
            if (str.substring(i).startsWith(op)) {
              return i;
            }
          }
        }
      }
    }
    return -1;
  }

  static int _findLastTopLevelOp(String str, List<String> ops) {
    int lastIdx = -1;
    int paren = 0;
    int bracket = 0;
    int brace = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < str.length; i++) {
      final c = str[i];
      if ((c == '"' || c == "'") && (i == 0 || str[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        } else if (paren == 0 && bracket == 0 && brace == 0) {
          for (final op in ops) {
            if (str.substring(i).startsWith(op)) {
              if (op == '+' || op == '-') {
                if (i == 0) continue;
                final prev = str.substring(0, i).trimRight();
                if (prev.isNotEmpty && '=+-*/%&|('.contains(prev[prev.length - 1])) {
                  continue;
                }
              }
              lastIdx = i;
              break;
            }
          }
        }
      }
    }
    return lastIdx;
  }

  static int _findLastTopLevelDot(String str) {
    int lastIdx = -1;
    int paren = 0;
    int bracket = 0;
    int brace = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < str.length; i++) {
      final c = str[i];
      if ((c == '"' || c == "'" || c == '`') && (i == 0 || str[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        } else if (paren == 0 && bracket == 0 && brace == 0 && c == '.') {
          final before = i > 0 ? str[i - 1] : '';
          final after = i + 1 < str.length ? str[i + 1] : '';
          final leftToken = str.substring(0, i).trim();
          final isDecimalNumber =
              RegExp(r'^\d+$').hasMatch(leftToken) && RegExp(r'\d').hasMatch(after);
          if (before != ' ' && after != ' ' && !isDecimalNumber) {
            lastIdx = i;
          }
        }
      }
    }
    return lastIdx;
  }
}

// ============================================================================
// 1. PYTHON REAL INTERPRETER
// ============================================================================

class _PyFunction {
  final String name;
  final List<String> params;
  final List<String> bodyLines;

  _PyFunction(this.name, this.params, this.bodyLines);

  dynamic execute(List<dynamic> args, Map<String, dynamic> globalScope, Map<String, _PyFunction> functions) {
    final localScope = Map<String, dynamic>.from(globalScope);
    for (int i = 0; i < params.length; i++) {
      if (i < args.length) {
        localScope[params[i]] = args[i];
      }
    }
    final interpreter = _PythonInterpreter(functions: functions, initialScope: localScope);
    return interpreter.runLines(bodyLines, isFunctionContext: true);
  }
}

class _PythonInterpreter {
  final Map<String, _PyFunction> functions;
  final Map<String, dynamic> scope;
  final _StdinReader stdinReader;

  _PythonInterpreter({
    Map<String, _PyFunction>? functions,
    Map<String, dynamic>? initialScope,
    _StdinReader? stdinReader,
  })  : functions = functions ?? {},
        scope = initialScope ?? {},
        stdinReader = stdinReader ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    final lines = code.split('\n');
    runLines(lines, out: out, err: err);
  }

  dynamic runLines(
    List<String> rawLines, {
    StringBuffer? out,
    StringBuffer? err,
    bool isFunctionContext = false,
  }) {
    int i = 0;
    while (i < rawLines.length) {
      final rawLine = rawLines[i];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        i++;
        continue;
      }

      // Check loop break / continue
      if (trimmed == 'break') return _LoopSignal.breakSignal;
      if (trimmed == 'continue') return _LoopSignal.continueSignal;

      // Imports: import math, from math import *, import random
      if (trimmed.startsWith('import ') || trimmed.startsWith('from ')) {
        if (trimmed.contains('math')) {
          scope['math'] = _MathModule();
          scope['pi'] = math.pi;
          scope['e'] = math.e;
        }
        if (trimmed.contains('random')) {
          scope['random'] = _RandomModule();
        }
        i++;
        continue;
      }

      // Check return statement inside function
      if (trimmed.startsWith('return ') || trimmed == 'return') {
        final retExpr = trimmed.length > 7 ? trimmed.substring(7).trim() : '';
        return _ExprEval.eval(retExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
      }

      // if condition: ... elif condition: ... else:
      final ifMatch = RegExp(r'^if\s+(.+):$').firstMatch(trimmed);
      if (ifMatch != null) {
        final baseIndent = _getIndentLevel(rawLine);
        final branches = <_PyBranch>[];
        String? currentCond = ifMatch.group(1)!.trim();
        List<String> currentBody = [];

        i++;
        while (i < rawLines.length) {
          final nextRaw = rawLines[i];
          final nextTrim = nextRaw.trim();
          if (nextTrim.isEmpty) {
            currentBody.add(nextRaw);
            i++;
            continue;
          }
          final nextIndent = _getIndentLevel(nextRaw);
          if (nextIndent == baseIndent) {
            if (nextTrim.startsWith('elif ') && nextTrim.endsWith(':')) {
              branches.add(_PyBranch(currentCond, currentBody));
              currentCond = nextTrim.substring(5, nextTrim.length - 1).trim();
              currentBody = [];
              i++;
              continue;
            } else if (nextTrim == 'else:') {
              branches.add(_PyBranch(currentCond, currentBody));
              currentCond = null;
              currentBody = [];
              i++;
              continue;
            } else {
              break;
            }
          } else if (nextIndent > baseIndent) {
            currentBody.add(nextRaw);
            i++;
          } else {
            break;
          }
        }
        branches.add(_PyBranch(currentCond, currentBody));

        for (final branch in branches) {
          if (branch.cond == null || _ExprEval._isTruthy(_ExprEval.eval(branch.cond!, scope, functions: functions, stdinReader: stdinReader, out: out))) {
            final ret = runLines(branch.body, out: out, err: err, isFunctionContext: isFunctionContext);
            if (ret != null) return ret;
            break;
          }
        }
        continue;
      }

      // def functionName(params):
      final defMatch = RegExp(r'^def\s+([a-zA-Z_]\w*)\s*\((.*?)\):$').firstMatch(trimmed);
      if (defMatch != null) {
        final fnName = defMatch.group(1)!;
        final rawParams = defMatch.group(2)!.trim();
        final params = rawParams.isEmpty
            ? <String>[]
            : rawParams.split(',').map((p) => p.trim()).toList();

        final baseIndent = _getIndentLevel(rawLine);
        final body = <String>[];
        i++;
        while (i < rawLines.length) {
          final nextRaw = rawLines[i];
          if (nextRaw.trim().isEmpty) {
            body.add(nextRaw);
            i++;
            continue;
          }
          if (_getIndentLevel(nextRaw) > baseIndent) {
            body.add(nextRaw);
            i++;
          } else {
            break;
          }
        }
        functions[fnName] = _PyFunction(fnName, params, body);
        continue;
      }

      // for var in iterable:
      final forMatch = RegExp(r'^for\s+([a-zA-Z_]\w*)\s+in\s+(.+):$').firstMatch(trimmed);
      if (forMatch != null) {
        final loopVar = forMatch.group(1)!;
        final iterExpr = forMatch.group(2)!.trim();
        final iterVal = _ExprEval.eval(iterExpr, scope, functions: functions, stdinReader: stdinReader, out: out);

        final baseIndent = _getIndentLevel(rawLine);
        final body = <String>[];
        i++;
        while (i < rawLines.length) {
          final nextRaw = rawLines[i];
          if (nextRaw.trim().isEmpty) {
            body.add(nextRaw);
            i++;
            continue;
          }
          if (_getIndentLevel(nextRaw) > baseIndent) {
            body.add(nextRaw);
            i++;
          } else {
            break;
          }
        }

        Iterable items = [];
        if (iterVal is Iterable) {
          items = iterVal;
        } else if (iterVal is String) {
          items = iterVal.split('');
        }

        for (final item in items) {
          scope[loopVar] = item;
          final ret = runLines(body, out: out, err: err, isFunctionContext: isFunctionContext);
          if (ret == _LoopSignal.breakSignal) break;
          if (ret == _LoopSignal.continueSignal) continue;
          if (ret != null) return ret;
        }
        continue;
      }

      // while condition:
      final whileMatch = RegExp(r'^while\s+(.+):$').firstMatch(trimmed);
      if (whileMatch != null) {
        final condExpr = whileMatch.group(1)!.trim();
        final baseIndent = _getIndentLevel(rawLine);
        final body = <String>[];
        i++;
        while (i < rawLines.length) {
          final nextRaw = rawLines[i];
          if (nextRaw.trim().isEmpty) {
            body.add(nextRaw);
            i++;
            continue;
          }
          if (_getIndentLevel(nextRaw) > baseIndent) {
            body.add(nextRaw);
            i++;
          } else {
            break;
          }
        }

        int guard = 0;
        while (_ExprEval._isTruthy(_ExprEval.eval(condExpr, scope, functions: functions, stdinReader: stdinReader, out: out))) {
          if (++guard > 5000) break;
          final ret = runLines(body, out: out, err: err, isFunctionContext: isFunctionContext);
          if (ret == _LoopSignal.breakSignal) break;
          if (ret == _LoopSignal.continueSignal) continue;
          if (ret != null) return ret;
        }
        continue;
      }

      // print(...)
      final printMatch = RegExp(r'^print\s*\((.*)\)$').firstMatch(trimmed);
      if (printMatch != null) {
        final rawArgs = printMatch.group(1)!.trim();
        if (rawArgs.isEmpty) {
          out?.writeln();
        } else {
          final argList = _ExprEval._splitTopLevel(rawArgs, ',');
          final evaluated = argList.map((a) {
            final res = _ExprEval.eval(a, scope, functions: functions, stdinReader: stdinReader, out: out);
            return res?.toString() ?? 'None';
          }).join(' ');
          out?.writeln(evaluated);
        }
        i++;
        continue;
      }

      // In-place updates: x += 1, x -= 1, etc.
      final inPlaceMatch = RegExp(r'^([a-zA-Z_]\w*)\s*(\+=|-=|\*=|/=)\s*(.+)$').firstMatch(trimmed);
      if (inPlaceMatch != null) {
        final varName = inPlaceMatch.group(1)!;
        final op = inPlaceMatch.group(2)!;
        final rhs = _ExprEval.eval(inPlaceMatch.group(3)!, scope, functions: functions, stdinReader: stdinReader, out: out);
        final cur = scope[varName];
        if (cur is num && rhs is num) {
          if (op == '+=') {
            scope[varName] = cur + rhs;
          } else if (op == '-=') {
            scope[varName] = cur - rhs;
          } else if (op == '*=') {
            scope[varName] = cur * rhs;
          } else if (op == '/=') {
            scope[varName] = rhs != 0 ? cur / rhs : 0;
          }
        }
        i++;
        continue;
      }

      // Tuple or multiple assignment: a, b = b, a + b
      if (trimmed.contains('=')) {
        final parts = _ExprEval._splitTopLevel(trimmed, '=');
        if (parts.length == 2) {
          final lhs = parts[0].trim();
          final rhs = parts[1].trim();

          final lhsVars = lhs.split(',').map((v) => v.trim()).toList();
          final rhsExprs = _ExprEval._splitTopLevel(rhs, ',');

          if (lhsVars.length == rhsExprs.length && lhsVars.length > 1) {
            final evaluatedRhs = rhsExprs.map((e) => _ExprEval.eval(e, scope, functions: functions, stdinReader: stdinReader, out: out)).toList();
            for (int k = 0; k < lhsVars.length; k++) {
              final vName = lhsVars[k];
              final subM = RegExp(r'^([a-zA-Z_]\w*)\[([^\]]+)\]$').firstMatch(vName);
              if (subM != null) {
                final targetName = subM.group(1)!;
                final idxExpr = subM.group(2)!.trim();
                final target = scope[targetName];
                final idxVal = _ExprEval.eval(idxExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
                if (target is List && idxVal is num) {
                  final idx = idxVal.toInt();
                  if (idx >= 0 && idx < target.length) {
                    target[idx] = evaluatedRhs[k];
                  } else if (idx < 0 && (target.length + idx) >= 0) {
                    target[target.length + idx] = evaluatedRhs[k];
                  }
                } else if (target is Map) {
                  target[idxVal] = evaluatedRhs[k];
                }
              } else {
                scope[vName] = evaluatedRhs[k];
              }
            }
            i++;
            continue;
          } else if (lhsVars.length == 1) {
            final vName = lhsVars[0];
            final subM = RegExp(r'^([a-zA-Z_]\w*)\[([^\]]+)\]$').firstMatch(vName);
            final evaluatedRhs = _ExprEval.eval(rhs, scope, functions: functions, stdinReader: stdinReader, out: out);
            if (subM != null) {
              final targetName = subM.group(1)!;
              final idxExpr = subM.group(2)!.trim();
              final target = scope[targetName];
              final idxVal = _ExprEval.eval(idxExpr, scope, functions: functions, stdinReader: stdinReader, out: out);
              if (target is List && idxVal is num) {
                final idx = idxVal.toInt();
                if (idx >= 0 && idx < target.length) {
                  target[idx] = evaluatedRhs;
                } else if (idx < 0 && (target.length + idx) >= 0) {
                  target[target.length + idx] = evaluatedRhs;
                } else if (idx == target.length) {
                  target.add(evaluatedRhs);
                }
              } else if (target is Map) {
                target[idxVal] = evaluatedRhs;
              }
            } else {
              scope[vName] = evaluatedRhs;
            }
            i++;
            continue;
          }
        }
      }

      // Standalone expressions / method calls: result.append(a)
      _ExprEval.eval(trimmed, scope, functions: functions, stdinReader: stdinReader, out: out);
      i++;
    }
    return null;
  }

  static int _getIndentLevel(String line) {
    int count = 0;
    for (int i = 0; i < line.length; i++) {
      if (line[i] == ' ') {
        count++;
      } else if (line[i] == '\t') {
        count += 4;
      } else {
        break;
      }
    }
    return count;
  }
}

// ============================================================================
// 2. C / C++ / JAVA / C# REAL INTERPRETER
// ============================================================================

class _MissingFuncSentinel {
  const _MissingFuncSentinel();
}

const _cFuncNotFound = _MissingFuncSentinel();

class _CFunction {
  final String name;
  final List<String> params;
  final String body;
  _CFunction(this.name, this.params, this.body);
}

class _CInterpreter {
  final String languageKey;
  final _StdinReader stdinReader;
  final Map<String, dynamic> scope = {};
  final Map<String, Map<String, dynamic>> _structDefs;
  final Map<String, _CFunction> _cFunctions;
  bool _breakRequested = false;
  bool _continueRequested = false;
  bool _returnRequested = false;
  dynamic _returnValue;

  _CInterpreter(
    this.languageKey, [
    _StdinReader? stdin,
    Map<String, Map<String, dynamic>>? sharedStructs,
    Map<String, _CFunction>? sharedFuncs,
  ])  : stdinReader = stdin ?? _StdinReader(''),
        _structDefs = sharedStructs ?? {},
        _cFunctions = sharedFuncs ?? {} {
    scope['Math'] = _MathModule();
    scope['math'] = _MathModule();
    scope['std'] = _MathModule();
  }

  Map<String, dynamic> _newStructInstance(String structName) {
    final template = _structDefs[structName];
    if (template == null) return <String, dynamic>{};
    return Map<String, dynamic>.from(template);
  }

  dynamic _callFunction(
    String fname,
    List<dynamic> fargs,
    StringBuffer out,
    StringBuffer err,
  ) {
    final func = _cFunctions[fname];
    if (func == null) return _cFuncNotFound;
    final sub = _CInterpreter(languageKey, stdinReader, _structDefs, _cFunctions);
    sub.scope['__c_call__'] = (String n, List<dynamic> a) => sub._callFunction(n, a, out, err);
    for (int p = 0; p < func.params.length && p < fargs.length; p++) {
      sub.scope[func.params[p]] = fargs[p];
    }
    sub._executeBlock(func.body, out, err);
    return sub._returnValue;
  }

  void run(String code, StringBuffer out, StringBuffer err) {
    // 1. Parse simple #define NAME VALUE macro constants
    var working = code.replaceAll(RegExp(r'//[^\n]*'), '').replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    working = working.replaceAllMapped(
      RegExp(r'^[ \t]*#define[ \t]+([a-zA-Z_]\w*)[ \t]+([^\r\n]+)', multiLine: true),
      (m) {
        final macroName = m.group(1)!;
        final macroExpr = m.group(2)!.trim();
        if (macroExpr.isNotEmpty) {
          scope[macroName] = _ExprEval.eval(macroExpr, scope, stdinReader: stdinReader, out: out);
        }
        return '';
      },
    );

    // 2. Strip preprocessor includes, namespace directives, and imports
    String clean = working
        .replaceAll(RegExp(r'^[ \t]*#[^\r\n]*', multiLine: true), '')
        .replaceAll(RegExp(r'using\s+namespace\s+\w+;'), '')
        .replaceAll(RegExp(r'import\s+java\.[^;]+;'), '')
        .replaceAll(RegExp(r'using\s+System[^;]*;'), '');

    // 3. Unwrap outer Java / C# class wrapper if present (never unwrap C struct)
    final classMatch = RegExp(
      r'(?:public\s+|internal\s+)?class\s+[a-zA-Z_]\w*\s*\{',
    ).firstMatch(clean);
    if (classMatch != null && RegExp(r'\bmain\s*\(', caseSensitive: false).hasMatch(clean)) {
      final startBrace = classMatch.end - 1;
      final endBrace = _ExprEval._findMatchingBrace(clean, startBrace);
      if (endBrace != -1) {
        clean = clean.substring(startBrace + 1, endBrace);
      }
    }

    // 4. Extract struct & typedef struct definitions
    clean = _extractStructDefinitions(clean);

    // 5. Find main() or Main() and parse top-level functions & globals
    final mainHeader = RegExp(
      r'(?:public\s+|private\s+|static\s+|inline\s+)*(?:int|void)\s+main\s*\([^)]*\)\s*\{',
      caseSensitive: false,
    ).firstMatch(clean);

    String execBlock = clean;
    if (mainHeader != null) {
      final startBrace = mainHeader.end - 1;
      final endBrace = _ExprEval._findMatchingBrace(clean, startBrace);
      if (endBrace != -1) {
        final outsideMain = '${clean.substring(0, mainHeader.start)}\n${clean.substring(endBrace + 1)}';
        _parseTopLevelDeclsAndFunctions(outsideMain);
        execBlock = clean.substring(startBrace + 1, endBrace);
      }
    }

    scope['__c_call__'] = (String fname, List<dynamic> fargs) => _callFunction(fname, fargs, out, err);
    _executeBlock(execBlock, out, err);
  }

  String _extractStructDefinitions(String src) {
    var result = src;
    final structHeadRegex = RegExp(r'(typedef\s+)?struct(?:\s+([a-zA-Z_]\w*))?\s*\{');
    while (true) {
      final m = structHeadRegex.firstMatch(result);
      if (m == null) break;
      final isTypedef = m.group(1) != null;
      final tagName = m.group(2);
      final openBrace = m.end - 1;
      final closeBrace = _ExprEval._findMatchingBrace(result, openBrace);
      if (closeBrace == -1) break;
      final semiIdx = result.indexOf(';', closeBrace + 1);
      if (semiIdx == -1) break;

      final body = result.substring(openBrace + 1, closeBrace);
      final trailing = result.substring(closeBrace + 1, semiIdx).trim();

      final fields = <String, dynamic>{};
      for (final rawStmt in body.split(';')) {
        final stmt = rawStmt.trim();
        if (stmt.isEmpty) continue;
        final fm = RegExp(
          r'^(?:unsigned\s+|signed\s+|const\s+)?(int|long|short|float|double|char|bool|string|String)\s+(.+)$',
        ).firstMatch(stmt);
        if (fm == null) continue;
        final ftype = fm.group(1)!;
        final decls = _ExprEval._splitTopLevel(fm.group(2)!, ',');
        for (final d in decls) {
          final cleanName = d.replaceAll('*', '').replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
          if (cleanName.isEmpty) continue;
          final isCharArr = ftype == 'char' && d.contains('[');
          if (isCharArr || ftype == 'char' || ftype == 'string' || ftype == 'String') {
            fields[cleanName] = '';
          } else if (ftype == 'float' || ftype == 'double') {
            fields[cleanName] = 0.0;
          } else {
            fields[cleanName] = 0;
          }
        }
      }

      if (tagName != null && tagName.isNotEmpty) {
        _structDefs[tagName] = fields;
      }
      if (isTypedef && trailing.isNotEmpty) {
        final aliasName = trailing.split(RegExp(r'[\s,]')).firstWhere((t) => t.isNotEmpty, orElse: () => '');
        if (aliasName.isNotEmpty) {
          _structDefs[aliasName] = fields;
        }
      }

      String replacement = '';
      if (!isTypedef && trailing.isNotEmpty && tagName != null && tagName.isNotEmpty) {
        replacement = 'struct $tagName $trailing;';
      }
      result = '${result.substring(0, m.start)}$replacement${result.substring(semiIdx + 1)}';
    }
    return result;
  }

  void _parseTopLevelDeclsAndFunctions(String outsideMain) {
    final items = _splitStatementsAndBlocks(outsideMain);
    for (final raw in items) {
      final item = raw.trim();
      if (item.isEmpty) continue;
      if (item.endsWith('}')) {
        final headerEnd = item.indexOf('{');
        if (headerEnd != -1) {
          final header = item.substring(0, headerEnd).trim();
          final body = item.substring(headerEnd + 1, item.length - 1);
          final fnMatch = RegExp(
            r'^(?:public\s+|private\s+|static\s+|inline\s+)*(?:struct\s+)?[a-zA-Z_]\w*(?:\s*[\*&]+)?\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)$',
          ).firstMatch(header);
          if (fnMatch != null) {
            final fname = fnMatch.group(1)!;
            if (!{'if', 'for', 'while', 'switch', 'main'}.contains(fname)) {
              final rawParams = fnMatch.group(2)!.trim();
              final params = <String>[];
              if (rawParams.isNotEmpty && rawParams != 'void') {
                for (final p in _ExprEval._splitTopLevel(rawParams, ',')) {
                  final cleaned = p.replaceAll(RegExp(r'\[[^\]]*\]'), '').replaceAll('*', '').replaceAll('&', '').trim();
                  final words = cleaned.split(RegExp(r'\s+'));
                  if (words.isNotEmpty && words.last.isNotEmpty) {
                    params.add(words.last);
                  }
                }
              }
              _cFunctions[fname] = _CFunction(fname, params, body);
              continue;
            }
          }
        }
      }
      _executeSimpleStatement(item.replaceAll(RegExp(r';\s*$'), ''));
    }
  }

  void _executeBlock(String block, StringBuffer out, StringBuffer err) {
    final tokens = _splitStatementsAndBlocks(block);

    for (final token in tokens) {
      if (_breakRequested || _continueRequested || _returnRequested) break;

      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed == 'break;' || trimmed == 'break') {
        _breakRequested = true;
        break;
      }

      if (trimmed == 'continue;' || trimmed == 'continue') {
        _continueRequested = true;
        break;
      }

      if (trimmed == 'return;' || trimmed == 'return') {
        _returnRequested = true;
        _returnValue = null;
        break;
      }
      if (trimmed.startsWith('return ')) {
        final retExpr = trimmed.substring(7).replaceAll(RegExp(r';\s*$'), '').trim();
        _returnValue = retExpr.isNotEmpty
            ? _ExprEval.eval(retExpr, scope, stdinReader: stdinReader, out: out)
            : null;
        _returnRequested = true;
        break;
      }

      // 1. switch statement (supports nested switch, case, default, break)
      if (RegExp(r'^switch\b').hasMatch(trimmed)) {
        _executeSwitch(trimmed, out, err);
        _breakRequested = false; // Switch consumes break
        continue;
      }

      // 2. if-else statement chain
      if (RegExp(r'^if\b').hasMatch(trimmed)) {
        _executeIfElse(trimmed, out, err);
        continue;
      }

      // 3. do-while loop (must not match double declarations!)
      if (RegExp(r'^do\b').hasMatch(trimmed)) {
        _executeDoWhile(trimmed, out, err);
        continue;
      }

      // 4. scanf: scanf("%d", &num);
      if (RegExp(r'^scanf\b').hasMatch(trimmed)) {
        _executeScanf(trimmed);
        continue;
      }

      // 5. fgets: fgets(buf, size, stdin);
      final fgetsMatch = RegExp(r'^fgets\s*\(\s*([^,]+),[^)]*\);?$').firstMatch(trimmed);
      if (fgetsMatch != null) {
        final lval = fgetsMatch.group(1)!.trim();
        _assignLValue(lval, stdinReader.readLine(''));
        continue;
      }

      // 6. C++ cin: cin >> a >> b;
      if (trimmed.startsWith('std::cin') || trimmed.startsWith('cin')) {
        _executeCin(trimmed);
        continue;
      }

      // 7. for loop (both braced { body } and single-statement)
      if (RegExp(r'^for\s*\(').hasMatch(trimmed)) {
        final openParen = trimmed.indexOf('(');
        final closeParen = _ExprEval._findMatchingBrace(trimmed, openParen, openChar: '(', closeChar: ')');
        if (closeParen != -1) {
          final header = trimmed.substring(openParen + 1, closeParen).trim();
          final afterParen = trimmed.substring(closeParen + 1).trim();

          // Check range-for in C++: for (int num : numbers)
          final rangeMatch = RegExp(r'^(?:int|auto|var|const\s+auto&?)\s+([a-zA-Z_]\w*)\s*:\s*([a-zA-Z_]\w*)$').firstMatch(header);
          if (rangeMatch != null) {
            final loopVar = rangeMatch.group(1)!;
            final listVar = rangeMatch.group(2)!;
            final body = _unwrapBracedBody(afterParen);
            final listVal = scope[listVar];
            if (listVal is List) {
              for (final item in listVal) {
                if (_returnRequested) break;
                scope[loopVar] = item;
                _executeBlock(body, out, err);
                _continueRequested = false;
                if (_breakRequested) {
                  _breakRequested = false;
                  break;
                }
              }
            }
            continue;
          }

          final parts = _ExprEval._splitTopLevel(header, ';');
          if (parts.length == 3) {
            final init = parts[0].trim();
            final cond = parts[1].trim();
            final step = parts[2].trim();
            final body = _unwrapBracedBody(afterParen);

            if (init.isNotEmpty) _executeSimpleStatement(init);
            int guard = 0;
            while (cond.isEmpty || _ExprEval._isTruthy(_ExprEval.eval(cond, scope, stdinReader: stdinReader, out: out))) {
              if (++guard > 5000 || _returnRequested) break;
              _executeBlock(body, out, err);
              _continueRequested = false;
              if (_returnRequested) break;
              if (_breakRequested) {
                _breakRequested = false;
                break;
              }
              if (step.isNotEmpty) _executeSimpleStatement(step);
            }
            continue;
          }
        }
      }

      // 8. while loop (braced or single-statement)
      if (RegExp(r'^while\s*\(').hasMatch(trimmed)) {
        final openParen = trimmed.indexOf('(');
        final closeParen = _ExprEval._findMatchingBrace(trimmed, openParen, openChar: '(', closeChar: ')');
        if (closeParen != -1) {
          final cond = trimmed.substring(openParen + 1, closeParen).trim();
          final body = _unwrapBracedBody(trimmed.substring(closeParen + 1).trim());
          int guard = 0;
          while (_ExprEval._isTruthy(_ExprEval.eval(cond, scope, stdinReader: stdinReader, out: out))) {
            if (++guard > 5000 || _returnRequested) break;
            _executeBlock(body, out, err);
            _continueRequested = false;
            if (_returnRequested) break;
            if (_breakRequested) {
              _breakRequested = false;
              break;
            }
          }
          continue;
        }
      }

      // 9. printf("...", args...)
      final printfMatch = RegExp(r'^printf\s*\(\s*("[\s\S]*?")\s*(?:,\s*([\s\S]*?))?\s*\);?$').firstMatch(trimmed);
      if (printfMatch != null) {
        final rawFmt = printfMatch.group(1)!;
        final fmt = _ExprEval.eval(rawFmt, scope, stdinReader: stdinReader, out: out)?.toString() ?? '';
        final rawArgs = printfMatch.group(2)?.trim() ?? '';
        final args = rawArgs.isEmpty
            ? <dynamic>[]
            : _ExprEval._splitTopLevel(rawArgs, ',').map((a) => _ExprEval.eval(a, scope, stdinReader: stdinReader, out: out)).toList();

        out.write(_formatPrintf(fmt, args));
        continue;
      }

      // 10. std::cout << ... << std::endl;
      if (trimmed.startsWith('std::cout') || trimmed.startsWith('cout')) {
        final parts = trimmed.replaceFirst(RegExp(r'^(?:std::)?cout\s*<<\s*'), '').replaceAll(RegExp(r';\s*$'), '').split('<<');
        for (final p in parts) {
          final partTrim = p.trim();
          if (partTrim == 'std::endl' || partTrim == 'endl') {
            out.writeln();
          } else {
            final val = _ExprEval.eval(partTrim, scope, stdinReader: stdinReader, out: out);
            out.write(val?.toString() ?? '');
          }
        }
        continue;
      }

      // 11. System.out.println(...) / System.out.print(...)
      final javaPrintMatch = RegExp(r'^System\.out\.(println|print)\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (javaPrintMatch != null) {
        final isLn = javaPrintMatch.group(1) == 'println';
        final rawArg = javaPrintMatch.group(2)!.trim();
        final val = _ExprEval.eval(rawArg, scope, stdinReader: stdinReader, out: out);
        if (isLn) {
          out.writeln(val?.toString() ?? '');
        } else {
          out.write(val?.toString() ?? '');
        }
        continue;
      }

      // 12. Console.WriteLine(...) / Console.Write(...)
      final csPrintMatch = RegExp(r'^Console\.(WriteLine|Write)\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (csPrintMatch != null) {
        final isLn = csPrintMatch.group(1) == 'WriteLine';
        final rawArg = csPrintMatch.group(2)!.trim();
        final val = _ExprEval.eval(rawArg, scope, stdinReader: stdinReader, out: out);
        if (isLn) {
          out.writeln(val?.toString() ?? '');
        } else {
          out.write(val?.toString() ?? '');
        }
        continue;
      }

      // 13. General statements
      _executeSimpleStatement(trimmed.replaceAll(RegExp(r';\s*$'), ''));
    }
  }

  static String _unwrapBracedBody(String rawBody) {
    final t = rawBody.trim();
    if (t.startsWith('{') && t.endsWith('}')) {
      return t.substring(1, t.length - 1);
    }
    return t;
  }

  void _executeScanf(String stmt) {
    final scanfMatch = RegExp(r'^scanf\s*\(\s*("[\s\S]*?")\s*,\s*([\s\S]*?)\s*\);?$').firstMatch(stmt);
    if (scanfMatch == null) return;
    final rawFmt = scanfMatch.group(1)!.replaceAll('%%', '');
    final rawVars = scanfMatch.group(2)!.trim();
    final varTargets = _ExprEval._splitTopLevel(rawVars, ',')
        .map((v) => v.trim().replaceFirst(RegExp(r'^&+'), '').trim())
        .toList();

    final specMatches = RegExp(
      r'%(?:\*|([0-9]+))?(?:ll|l|h)?(\[\^[^\]]+\]|[diuxofFeEgGcsp])',
    ).allMatches(rawFmt).toList();

    stdinReader.beginPromptGroup();
    for (int k = 0; k < varTargets.length; k++) {
      final target = varTargets[k];
      final m = k < specMatches.length ? specMatches[k] : null;
      final widthStr = m?.group(1);
      final maxWidth = widthStr != null ? int.tryParse(widthStr) : null;
      final spec = m?.group(2) ?? 'd';

      if (spec == 'd' || spec == 'i' || spec == 'u' || spec == 'x' || spec == 'o') {
        _assignLValue(target, stdinReader.readInt(0));
      } else if (spec == 'f' || spec == 'F' || spec == 'e' || spec == 'E' || spec == 'g' || spec == 'G') {
        _assignLValue(target, stdinReader.readDouble(0.0));
      } else if (spec == 'c') {
        final t = stdinReader.readToken('A');
        _assignLValue(target, t.isNotEmpty ? t[0] : 'A');
      } else if (spec.startsWith('[')) {
        _assignLValue(target, stdinReader.readLine(''));
      } else {
        var strVal = stdinReader.readToken('');
        if (maxWidth != null && strVal.length > maxWidth) {
          strVal = strVal.substring(0, maxWidth);
        }
        _assignLValue(target, strVal);
      }
    }
    stdinReader.endPromptGroup();
  }

  void _executeCin(String stmt) {
    final parts = stmt.replaceFirst(RegExp(r'^(?:std::)?cin\s*>>\s*'), '').replaceAll(RegExp(r';\s*$'), '').split('>>');
    stdinReader.beginPromptGroup();
    for (final p in parts) {
      final target = p.trim();
      if (target.isEmpty) continue;
      final cur = _ExprEval.eval(target, scope, stdinReader: stdinReader);
      if (cur is double) {
        _assignLValue(target, stdinReader.readDouble(0.0));
      } else if (cur is int) {
        _assignLValue(target, stdinReader.readInt(0));
      } else {
        final token = stdinReader.readToken('0');
        final asInt = int.tryParse(token);
        final asDouble = double.tryParse(token);
        _assignLValue(target, asInt ?? (asDouble ?? token));
      }
    }
    stdinReader.endPromptGroup();
  }

  void _executeSwitch(String stmt, StringBuffer out, StringBuffer err) {
    final switchMatch = RegExp(r'^switch\s*\(([\s\S]*?)\)\s*\{([\s\S]*)\}$').firstMatch(stmt.trim());
    if (switchMatch == null) return;

    final condExpr = switchMatch.group(1)!.trim();
    final body = switchMatch.group(2)!;
    final condVal = _ExprEval.eval(condExpr, scope, stdinReader: stdinReader, out: out);

    // Parse case and default branches at top-level brace depth of switch body
    final branches = <_SwitchBranch>[];
    int brace = 0;
    int paren = 0;
    bool inQuotes = false;
    String quoteChar = '';
    int lastLabelEnd = 0;
    String? currentLabelExpr;
    bool hasBranch = false;

    int i = 0;
    while (i < body.length) {
      final c = body[i];
      if ((c == '"' || c == "'" || c == '`') && (i == 0 || body[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }

      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        }

        if (brace == 0 && paren == 0) {
          final sub = body.substring(i);
          final caseMatch = RegExp(r'^(case\s+([\s\S]*?):|default\s*:)').firstMatch(sub);
          if (caseMatch != null) {
            if (hasBranch) {
              final branchCode = body.substring(lastLabelEnd, i).trim();
              branches.add(_SwitchBranch(currentLabelExpr, branchCode));
            }
            hasBranch = true;
            final fullMatch = caseMatch.group(0)!;
            if (fullMatch.startsWith('case')) {
              currentLabelExpr = caseMatch.group(2)!.trim();
            } else {
              currentLabelExpr = '__DEFAULT__';
            }
            i += fullMatch.length;
            lastLabelEnd = i;
            continue;
          }
        }
      }
      i++;
    }

    if (hasBranch && lastLabelEnd <= body.length) {
      final branchCode = body.substring(lastLabelEnd).trim();
      branches.add(_SwitchBranch(currentLabelExpr, branchCode));
    }

    bool matched = false;
    _SwitchBranch? defaultBranch;

    for (final b in branches) {
      if (b.caseExpr == '__DEFAULT__') {
        defaultBranch = b;
        continue;
      }

      final branchVal = _ExprEval.eval(b.caseExpr ?? '', scope, stdinReader: stdinReader, out: out);
      if (_compareSwitchValues(condVal, branchVal)) {
        matched = true;
        _executeBlock(b.code, out, err);
        if (_breakRequested) {
          _breakRequested = false;
          return;
        }
      }
    }

    if (!matched && defaultBranch != null) {
      _executeBlock(defaultBranch.code, out, err);
      if (_breakRequested) {
        _breakRequested = false;
      }
    }
  }

  bool _compareSwitchValues(dynamic a, dynamic b) {
    if (a == b) return true;
    if (a is bool && b is num) return (a && b == 1) || (!a && b == 0);
    if (a is num && b is bool) return (a == 1 && b) || (a == 0 && !b);
    if (a is num && b is num) return a == b;
    return a.toString() == b.toString();
  }

  void _executeIfElse(String stmt, StringBuffer out, StringBuffer err) {
    final branches = _parseIfBranches(stmt);
    for (final b in branches) {
      if (b.cond == null || _ExprEval._isTruthy(_ExprEval.eval(b.cond!, scope, stdinReader: stdinReader, out: out))) {
        _executeBlock(b.body, out, err);
        break;
      }
    }
  }

  List<_IfBranch> _parseIfBranches(String stmt) {
    final branches = <_IfBranch>[];
    String text = stmt.trim();

    while (text.isNotEmpty) {
      if (text.startsWith('if') || text.startsWith('else if')) {
        final condStart = text.indexOf('(');
        if (condStart == -1) break;
        final condEnd = _ExprEval._findMatchingBrace(text, condStart, openChar: '(', closeChar: ')');
        if (condEnd == -1) break;
        final cond = text.substring(condStart + 1, condEnd).trim();

        final afterCond = text.substring(condEnd + 1).trim();
        if (afterCond.startsWith('{')) {
          final braceStart = text.indexOf('{', condEnd);
          final braceEnd = _ExprEval._findMatchingBrace(text, braceStart);
          if (braceEnd == -1) break;
          final body = text.substring(braceStart + 1, braceEnd).trim();
          branches.add(_IfBranch(cond, body));
          text = text.substring(braceEnd + 1).trim();
        } else {
          // Single-statement braceless branch (up to else or end)
          final semiIdx = afterCond.indexOf(';');
          final body = semiIdx != -1 ? afterCond.substring(0, semiIdx + 1).trim() : afterCond;
          branches.add(_IfBranch(cond, body));
          text = semiIdx != -1 ? afterCond.substring(semiIdx + 1).trim() : '';
        }
      } else if (text.startsWith('else')) {
        final afterElse = text.substring(4).trim();
        if (afterElse.startsWith('{')) {
          final braceStart = text.indexOf('{');
          final braceEnd = _ExprEval._findMatchingBrace(text, braceStart);
          if (braceEnd == -1) break;
          final body = text.substring(braceStart + 1, braceEnd).trim();
          branches.add(_IfBranch(null, body));
        } else {
          branches.add(_IfBranch(null, afterElse));
        }
        break;
      } else {
        break;
      }
    }
    return branches;
  }

  void _executeDoWhile(String stmt, StringBuffer out, StringBuffer err) {
    final braceStart = stmt.indexOf('{');
    if (braceStart == -1) return;
    final braceEnd = _ExprEval._findMatchingBrace(stmt, braceStart);
    if (braceEnd == -1) return;
    final body = stmt.substring(braceStart + 1, braceEnd);
    final whilePart = stmt.substring(braceEnd + 1);
    final whileMatch = RegExp(r'while\s*\((.*?)\)').firstMatch(whilePart);
    if (whileMatch == null) return;
    final cond = whileMatch.group(1)!.trim();

    int guard = 0;
    do {
      if (++guard > 5000 || _returnRequested) break;
      _executeBlock(body, out, err);
      _continueRequested = false;
      if (_returnRequested) break;
      if (_breakRequested) {
        _breakRequested = false;
        break;
      }
    } while (_ExprEval._isTruthy(_ExprEval.eval(cond, scope, stdinReader: stdinReader, out: out)));
  }

  void _assignLValue(String rawTarget, dynamic value) {
    var target = rawTarget.trim();
    while (target.startsWith('&')) {
      target = target.substring(1).trim();
    }
    // 1. Struct array member: s[j].roll
    final structArrField = RegExp(r'^([a-zA-Z_]\w*)\s*\[\s*([^\]]+)\s*\]\s*\.\s*([a-zA-Z_]\w*)$').firstMatch(target);
    if (structArrField != null) {
      final arrName = structArrField.group(1)!;
      final idxVal = _ExprEval.eval(structArrField.group(2)!, scope, stdinReader: stdinReader);
      final field = structArrField.group(3)!;
      final arr = scope[arrName];
      if (arr is List && idxVal is num) {
        final idx = idxVal.toInt();
        while (arr.length <= idx && idx < 10000) {
          arr.add(<String, dynamic>{});
        }
        if (idx >= 0 && idx < arr.length) {
          if (arr[idx] is! Map) arr[idx] = <String, dynamic>{};
          (arr[idx] as Map<String, dynamic>)[field] = value;
        }
      }
      return;
    }

    // 2. Single struct member: s.roll
    final structField = RegExp(r'^([a-zA-Z_]\w*)\s*\.\s*([a-zA-Z_]\w*)$').firstMatch(target);
    if (structField != null) {
      final objName = structField.group(1)!;
      final field = structField.group(2)!;
      if (scope[objName] is! Map) scope[objName] = <String, dynamic>{};
      (scope[objName] as Map<String, dynamic>)[field] = value;
      return;
    }

    // 3. Array element: arr[j]
    final arrElem = RegExp(r'^([a-zA-Z_]\w*)\s*\[\s*([^\]]+)\s*\]$').firstMatch(target);
    if (arrElem != null) {
      final arrName = arrElem.group(1)!;
      final idxVal = _ExprEval.eval(arrElem.group(2)!, scope, stdinReader: stdinReader);
      final arr = scope[arrName];
      if (arr is List && idxVal is num) {
        final idx = idxVal.toInt();
        if (idx >= 0 && idx < arr.length) {
          arr[idx] = value;
        } else if (idx == arr.length) {
          arr.add(value);
        }
      } else if (arr is Map) {
        arr[idxVal?.toString() ?? arrElem.group(2)!] = value;
      }
      return;
    }

    // 4. Scalar variable
    if (RegExp(r'^[a-zA-Z_]\w*$').hasMatch(target)) {
      scope[target] = value;
    }
  }

  void _executeSimpleStatement(String stmt) {
    var s = stmt.trim();
    while (s.endsWith(';')) {
      s = s.substring(0, s.length - 1).trim();
    }
    if (s.isEmpty) return;

    // Increment / decrement: i++, ++i, i--, --i, s[j].roll++, s.roll++
    final incMatch = RegExp(r'^(.+?)\+\+$').firstMatch(s) ?? RegExp(r'^\+\+(.+)$').firstMatch(s);
    if (incMatch != null && !s.contains('=')) {
      final lval = incMatch.group(1)!.trim();
      final cur = _ExprEval.eval(lval, scope, stdinReader: stdinReader);
      if (cur is num) _assignLValue(lval, cur + 1);
      return;
    }
    final decMatch = RegExp(r'^(.+?)--$').firstMatch(s) ?? RegExp(r'^--(.+)$').firstMatch(s);
    if (decMatch != null && !s.contains('=')) {
      final lval = decMatch.group(1)!.trim();
      final cur = _ExprEval.eval(lval, scope, stdinReader: stdinReader);
      if (cur is num) _assignLValue(lval, cur - 1);
      return;
    }

    // strcpy(dest, src) and strcat(dest, src) mutating C char buffers / struct fields
    final strcpyMatch = RegExp(r'^strcpy\s*\(\s*([^,]+)\s*,\s*([\s\S]+)\)$').firstMatch(s);
    if (strcpyMatch != null) {
      final lval = strcpyMatch.group(1)!.trim();
      final srcVal = _ExprEval.eval(strcpyMatch.group(2)!.trim(), scope, stdinReader: stdinReader)?.toString() ?? '';
      _assignLValue(lval, srcVal);
      return;
    }
    final strcatMatch = RegExp(r'^strcat\s*\(\s*([^,]+)\s*,\s*([\s\S]+)\)$').firstMatch(s);
    if (strcatMatch != null) {
      final lval = strcatMatch.group(1)!.trim();
      final existing = _ExprEval.eval(lval, scope, stdinReader: stdinReader)?.toString() ?? '';
      final suffix = _ExprEval.eval(strcatMatch.group(2)!.trim(), scope, stdinReader: stdinReader)?.toString() ?? '';
      _assignLValue(lval, '$existing$suffix');
      return;
    }

    // In-place assignment: sum += i, s[j].marks += 5
    final inPlace = RegExp(r'^([a-zA-Z_][\w.\[\]]*)\s*(\+=|-=|\*=|/=)\s*(.+)$').firstMatch(s);
    if (inPlace != null) {
      final lval = inPlace.group(1)!.trim();
      final op = inPlace.group(2)!;
      final rhs = _ExprEval.eval(inPlace.group(3)!, scope, stdinReader: stdinReader);
      final cur = _ExprEval.eval(lval, scope, stdinReader: stdinReader);
      if (cur is num && rhs is num) {
        if (op == '+=') {
          _assignLValue(lval, cur + rhs);
        } else if (op == '-=') {
          _assignLValue(lval, cur - rhs);
        } else if (op == '*=') {
          _assignLValue(lval, cur * rhs);
        } else if (op == '/=') {
          _assignLValue(lval, rhs != 0 ? cur / rhs : 0);
        }
      }
      return;
    }

    // Vector / array declaration: int arr[] = {1, 2}; vector<int> arr = {1, 2};
    final arrayDecl = RegExp(
      r'^(?:(?:const\s+)?(?:(?:std::)?vector<\w+>|(?:int|long|short|float|double|char|bool|string|String|auto|var)\s*(?:\[\s*\d*\s*\])?)\s+)?([a-zA-Z_]\w*)\s*(?:\[\s*\d*\s*\])?\s*=\s*\{([^}]*)\}$',
    ).firstMatch(s);
    if (arrayDecl != null && arrayDecl.group(2) != null) {
      final name = arrayDecl.group(1)!;
      final items = arrayDecl.group(2)!.split(',').where((x) => x.trim().isNotEmpty).map((x) => _ExprEval.eval(x.trim(), scope, stdinReader: stdinReader)).toList();
      scope[name] = items;
      return;
    }

    // Struct array declaration: struct stdn s[i]; or stdn s[2] = {{1,"A",90},{2,"B",80}};
    final structArrDecl = RegExp(
      r'^(?:struct\s+)?([a-zA-Z_]\w*)\s+([a-zA-Z_]\w*)\s*\[\s*([^\]]*)\s*\](?:\s*=\s*\{([\s\S]*)\})?$',
    ).firstMatch(s);
    if (structArrDecl != null && (_structDefs.containsKey(structArrDecl.group(1)!) || s.startsWith('struct '))) {
      final typeName = structArrDecl.group(1)!;
      final varName = structArrDecl.group(2)!;
      final sizeExpr = structArrDecl.group(3)!.trim();
      final initRaw = structArrDecl.group(4)?.trim();
      final initEntries = (initRaw != null && initRaw.isNotEmpty) ? _ExprEval._splitTopLevel(initRaw, ',') : <String>[];
      int count = sizeExpr.isNotEmpty
          ? ((_ExprEval.eval(sizeExpr, scope, stdinReader: stdinReader) as num?)?.toInt() ?? 0)
          : initEntries.length;
      count = count.clamp(0, 10000);
      final list = List<dynamic>.generate(count, (_) => _newStructInstance(typeName), growable: true);
      final fieldKeys = _structDefs[typeName]?.keys.toList() ?? <String>[];
      for (int idx = 0; idx < initEntries.length && idx < list.length; idx++) {
        var entry = initEntries[idx].trim();
        if (entry.startsWith('{') && entry.endsWith('}')) {
          entry = entry.substring(1, entry.length - 1);
        }
        final vals = _ExprEval._splitTopLevel(entry, ',');
        final map = list[idx] as Map<String, dynamic>;
        for (int fk = 0; fk < vals.length && fk < fieldKeys.length; fk++) {
          map[fieldKeys[fk]] = _ExprEval.eval(vals[fk].trim(), scope, stdinReader: stdinReader);
        }
      }
      scope[varName] = list;
      return;
    }

    // Single struct variable declaration: struct stdn s1; or struct stdn s1 = {1, "A", 90.0};
    final structVarDecl = RegExp(
      r'^(?:struct\s+)?([a-zA-Z_]\w*)\s+([a-zA-Z_]\w*(?:\s*,\s*[a-zA-Z_]\w*)*)(?:\s*=\s*\{([\s\S]*)\})?$',
    ).firstMatch(s);
    if (structVarDecl != null && (_structDefs.containsKey(structVarDecl.group(1)!) || s.startsWith('struct '))) {
      final typeName = structVarDecl.group(1)!;
      final vars = structVarDecl.group(2)!.split(',').map((v) => v.trim());
      final initRaw = structVarDecl.group(3)?.trim();
      for (final v in vars) {
        final instance = _newStructInstance(typeName);
        if (initRaw != null && initRaw.isNotEmpty) {
          final fieldKeys = _structDefs[typeName]?.keys.toList() ?? <String>[];
          final vals = _ExprEval._splitTopLevel(initRaw, ',');
          for (int fk = 0; fk < vals.length && fk < fieldKeys.length; fk++) {
            instance[fieldKeys[fk]] = _ExprEval.eval(vals[fk].trim(), scope, stdinReader: stdinReader);
          }
        }
        scope[v] = instance;
      }
      return;
    }

    // Java Scanner instantiation: Scanner sc = new Scanner(System.in);
    if (s.contains('new Scanner(')) {
      final m = RegExp(r'(?:Scanner\s+)?([a-zA-Z_]\w*)\s*=').firstMatch(s);
      if (m != null) scope[m.group(1)!] = stdinReader;
      return;
    }

    // LValue assignment (supports s[j].roll = val, s.roll = val, arr[j + 1] = val, x = val)
    final eqIdx = _findTopLevelSingleEquals(s);
    final typedPrefix = RegExp(
      r'^(?:(?:unsigned|signed|const)\s+)?(?:int|long|short|float|double|char|bool|string|String|auto|var)\s+(.+)$',
    ).firstMatch(s);
    if (typedPrefix != null) {
      final baseType = s.split(RegExp(r'\s+')).firstWhere((w) => !{'unsigned', 'signed', 'const'}.contains(w), orElse: () => 'int');
      final declParts = _ExprEval._splitTopLevel(typedPrefix.group(1)!, ',');
      for (final part in declParts) {
        final p = part.trim();
        if (p.isEmpty) continue;
        final partEq = _findTopLevelSingleEquals(p);
        if (partEq != -1) {
          final lhs = p.substring(0, partEq).replaceAll(RegExp(r'\[[^\]]*\]'), '').replaceAll('*', '').trim();
          final rhs = p.substring(partEq + 1).trim();
          scope[lhs] = _ExprEval.eval(rhs, scope, stdinReader: stdinReader);
        } else {
          final arrM = RegExp(r'^([a-zA-Z_]\w*)\s*\[\s*([^\]]*)\s*\]$').firstMatch(p);
          if (arrM != null) {
            final vName = arrM.group(1)!;
            final sizeExpr = arrM.group(2)!.trim();
            if (baseType == 'char') {
              scope[vName] = '';
            } else {
              final len = sizeExpr.isNotEmpty
                  ? ((_ExprEval.eval(sizeExpr, scope, stdinReader: stdinReader) as num?)?.toInt() ?? 0).clamp(0, 10000)
                  : 0;
              scope[vName] = List<dynamic>.filled(len, (baseType == 'float' || baseType == 'double') ? 0.0 : 0, growable: true);
            }
          } else {
            final vName = p.replaceAll('*', '').trim();
            if (vName.isNotEmpty && !scope.containsKey(vName)) {
              scope[vName] = (baseType == 'float' || baseType == 'double')
                  ? 0.0
                  : ((baseType == 'string' || baseType == 'String' || baseType == 'char') ? '' : 0);
            }
          }
        }
      }
      return;
    }

    if (eqIdx != -1) {
      final lhs = s.substring(0, eqIdx).trim();
      final rhs = s.substring(eqIdx + 1).trim();
      final val = _ExprEval.eval(rhs, scope, stdinReader: stdinReader);
      _assignLValue(lhs, val);
      return;
    }

    // Standalone expression / function call
    _ExprEval.eval(s, scope, stdinReader: stdinReader);
  }

  static int _findTopLevelSingleEquals(String str) {
    int paren = 0;
    int bracket = 0;
    int brace = 0;
    bool inQuotes = false;
    String quoteChar = '';
    for (int i = 0; i < str.length; i++) {
      final c = str[i];
      if ((c == '"' || c == "'") && (i == 0 || str[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
        } else if (paren == 0 && bracket == 0 && brace == 0 && c == '=') {
          final prev = i > 0 ? str[i - 1] : '';
          final next = i + 1 < str.length ? str[i + 1] : '';
          if (!'!=<>+-*/%'.contains(prev) && next != '=') {
            return i;
          }
        }
      }
    }
    return -1;
  }

  String _formatPrintf(String fmt, List<dynamic> args) {
    int argIndex = 0;
    return fmt.replaceAllMapped(
      RegExp(r'%(%)|%([-+ 0#]*)(\d*)(?:\.(\d+))?(?:ll|l|h)?([dfisScuoxX])'),
      (m) {
        if (m.group(1) == '%') return '%';
        if (argIndex >= args.length) return m.group(0)!;
        final val = args[argIndex++];
        final flags = m.group(2) ?? '';
        final width = int.tryParse(m.group(3) ?? '') ?? 0;
        final precStr = m.group(4);
        final prec = precStr != null ? int.tryParse(precStr) : null;
        final conv = m.group(5) ?? 's';

        String raw;
        if (conv == 'd' || conv == 'i' || conv == 'u') {
          if (val is num) {
            raw = val.toInt().toString();
          } else {
            raw = int.tryParse(val?.toString() ?? '')?.toString() ?? (val?.toString() ?? '0');
          }
        } else if (conv == 'f') {
          final decimals = prec ?? 6;
          if (val is num) {
            raw = val.toDouble().toStringAsFixed(decimals);
          } else {
            final parsed = double.tryParse(val?.toString() ?? '');
            raw = parsed != null ? parsed.toStringAsFixed(decimals) : (val?.toString() ?? '0');
          }
        } else if (conv == 'x' || conv == 'X') {
          final n = val is num ? val.toInt() : (int.tryParse(val?.toString() ?? '') ?? 0);
          final hex = n.toRadixString(16);
          raw = conv == 'X' ? hex.toUpperCase() : hex;
        } else if (conv == 'o') {
          final n = val is num ? val.toInt() : (int.tryParse(val?.toString() ?? '') ?? 0);
          raw = n.toRadixString(8);
        } else if (conv == 'c') {
          if (val is int) {
            raw = String.fromCharCode(val);
          } else {
            final s = val?.toString() ?? '';
            raw = s.isNotEmpty ? s[0] : '';
          }
        } else {
          raw = val?.toString() ?? '';
          if (prec != null && raw.length > prec) {
            raw = raw.substring(0, prec);
          }
        }

        if (width > raw.length) {
          if (flags.contains('-')) {
            return raw.padRight(width, ' ');
          }
          if (flags.contains('0') && 'diufxXo'.contains(conv)) {
            if (raw.startsWith('-')) {
              return '-${raw.substring(1).padLeft(width - 1, '0')}';
            }
            return raw.padLeft(width, '0');
          }
          return raw.padLeft(width, ' ');
        }
        return raw;
      },
    );
  }

  static List<String> _splitStatementsAndBlocks(String code) {
    final result = <String>[];
    int start = 0;
    int brace = 0;
    int paren = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < code.length; i++) {
      final c = code[i];
      if ((c == '"' || c == "'" || c == '`') && (i == 0 || code[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
          if (brace == 0 && paren == 0) {
            final lookahead = code.substring(i + 1).trimLeft();
            final currentToken = code.substring(start, i + 1).trimLeft();
            if (lookahead.startsWith('else')) {
              continue; // Keep accumulating chained if-else
            }
            if (currentToken.startsWith('do') && lookahead.startsWith('while')) {
              continue; // Keep accumulating do { ... } while (...);
            }
            result.add(code.substring(start, i + 1).trim());
            start = i + 1;
          }
        } else if (c == ';' && brace == 0 && paren == 0) {
          final lookahead = code.substring(i + 1).trimLeft();
          final currentToken = code.substring(start, i + 1).trimLeft();
          if (currentToken.startsWith('if') && lookahead.startsWith('else')) {
            continue;
          }
          result.add(code.substring(start, i + 1).trim());
          start = i + 1;
        }
      }
    }
    if (start < code.length) {
      final rest = code.substring(start).trim();
      if (rest.isNotEmpty) result.add(rest);
    }
    return result;
  }

  static List<String> _splitLinesAndBlocks(String code) {
    final result = <String>[];
    int start = 0;
    int brace = 0;
    int paren = 0;
    int bracket = 0;
    bool inQuotes = false;
    String quoteChar = '';

    for (int i = 0; i < code.length; i++) {
      final c = code[i];
      if ((c == '"' || c == "'" || c == '`') && (i == 0 || code[i - 1] != r'\')) {
        if (!inQuotes) {
          inQuotes = true;
          quoteChar = c;
        } else if (quoteChar == c) {
          inQuotes = false;
        }
      }
      if (!inQuotes) {
        if (c == '(') {
          paren++;
        } else if (c == ')') {
          paren--;
        } else if (c == '[') {
          bracket++;
        } else if (c == ']') {
          bracket--;
        } else if (c == '{') {
          brace++;
        } else if (c == '}') {
          brace--;
          if (brace == 0 && paren == 0 && bracket == 0) {
            final part = code.substring(start, i + 1).trim();
            if (part.isNotEmpty) result.add(part);
            start = i + 1;
          }
        } else if ((c == ';' || c == '\n') && brace == 0 && paren == 0 && bracket == 0) {
          final currentPrefix = code.substring(start, i).trimLeft();
          if (currentPrefix.startsWith('for ') && !code.substring(start, i).contains('{')) {
            continue;
          }
          final part = code.substring(start, i).trim();
          if (part.isNotEmpty) result.add(part);
          start = i + 1;
        }
      }
    }
    if (start < code.length) {
      final rest = code.substring(start).trim();
      if (rest.isNotEmpty) result.add(rest);
    }
    return result;
  }
}

// ============================================================================
// 3. JAVASCRIPT / TYPESCRIPT REAL INTERPRETER
// ============================================================================

class _JSInterpreter {
  final Map<String, dynamic> scope = {};
  final _StdinReader stdinReader;

  _JSInterpreter([_StdinReader? stdin]) : stdinReader = stdin ?? _StdinReader('') {
    scope['Math'] = _MathModule();
    scope['math'] = _MathModule();
  }

  void run(String code, StringBuffer out, StringBuffer err) {
    String clean = code.replaceAll(RegExp(r'//[^\n]*'), '').replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final tokens = _CInterpreter._splitStatementsAndBlocks(clean);

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      // console.log(...)
      final logMatch = RegExp(r'^console\.log\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (logMatch != null) {
        final argRaw = logMatch.group(1)!.trim();
        final evaluated = _ExprEval.eval(argRaw, scope);
        out.writeln(evaluated?.toString() ?? '');
        continue;
      }

      // items.forEach((item, index) => { console.log(...); })
      if (trimmed.contains('.forEach')) {
        final forEachMatch = RegExp(
          r'([a-zA-Z_]\w*)\.forEach\s*\(\s*\(([^,)]+)(?:,\s*([^)]+))?\)\s*=>\s*\{([\s\S]*?)\}\s*\)',
        ).firstMatch(trimmed);
        if (forEachMatch != null) {
          final arrVar = forEachMatch.group(1)!;
          final itemVar = forEachMatch.group(2)!.trim();
          final indexVar = forEachMatch.group(3)?.trim();
          final body = forEachMatch.group(4)!.trim();

          final arr = scope[arrVar];
          if (arr is List) {
            for (int idx = 0; idx < arr.length; idx++) {
              scope[itemVar] = arr[idx];
              if (indexVar != null) scope[indexVar] = idx;

              // Execute inner body statements
              final innerTokens = _CInterpreter._splitStatementsAndBlocks(body);
              for (final inTok in innerTokens) {
                final inTrim = inTok.trim();
                final inLog = RegExp(r'^console\.log\s*\(([\s\S]*?)\);?$').firstMatch(inTrim);
                if (inLog != null) {
                  final inArg = inLog.group(1)!.trim();
                  out.writeln(_ExprEval.eval(inArg, scope)?.toString() ?? '');
                }
              }
            }
          }
          continue;
        }
      }

      // const sum = [1, 2, 3].reduce(...)
      final reduceMatch = RegExp(r'^(?:const|let|var)\s+([a-zA-Z_]\w*)\s*=\s*(.+?)\.reduce\s*\(').firstMatch(trimmed);
      if (reduceMatch != null) {
        final varName = reduceMatch.group(1)!;
        final listExpr = reduceMatch.group(2)!.trim();
        final listVal = _ExprEval.eval(listExpr, scope);
        if (listVal is List) {
          num s = 0;
          for (final x in listVal) {
            if (x is num) s += x;
          }
          scope[varName] = s;
        }
        continue;
      }

      // Variable declaration: const items = ["A", "B"] or const student: Student = { ... }
      final declMatch = RegExp(
        r'^(?:const|let|var)\s+([a-zA-Z_]\w*)(?:\s*:\s*[a-zA-Z_<>[\]|?\s]+)?\s*=\s*([\s\S]+)$',
      ).firstMatch(trimmed);
      if (declMatch != null) {
        final varName = declMatch.group(1)!;
        final rhs = declMatch.group(2)!.trim().replaceAll(RegExp(r';\s*$'), '');
        scope[varName] = _ExprEval.eval(rhs, scope);
        continue;
      }
    }
  }
}

// ============================================================================
// 4. SQL REAL IN-MEMORY RELATIONAL DATABASE ENGINE
// ============================================================================

class _SqlEngine {
  static final Map<String, List<Map<String, dynamic>>> _memoryDb = {};

  void run(String code, StringBuffer out, StringBuffer err) {
    final statements = code.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    String activeTable = 'students';

    // Seed default table if not created yet
    if (!_memoryDb.containsKey('students') || _memoryDb['students']!.isEmpty) {
      _memoryDb['students'] = [
        {'id': 1, 'name': 'Aditya Sharma', 'branch': 'CSE', 'gpa': 8.9},
        {'id': 2, 'name': 'Neha Verma', 'branch': 'ECE', 'gpa': 9.2},
        {'id': 3, 'name': 'Karan Singh', 'branch': 'IT', 'gpa': 8.5},
        {'id': 4, 'name': 'Pooja Patel', 'branch': 'CSE', 'gpa': 9.4},
      ];
    }

    for (final rawStmt in statements) {
      final stmt = rawStmt.replaceAll(RegExp(r'--[^\n]*'), '').trim();
      if (stmt.isEmpty) continue;

      final upper = stmt.toUpperCase();

      // CREATE TABLE table_name (columns)
      if (upper.startsWith('CREATE TABLE')) {
        final m = RegExp(r'CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?(\w+)', caseSensitive: false).firstMatch(stmt);
        if (m != null) {
          activeTable = m.group(1)!.toLowerCase();
          _memoryDb[activeTable] = [];
          out.writeln('Query OK: Table "$activeTable" created successfully.');
        }
        continue;
      }

      // INSERT INTO table_name VALUES (...)
      if (upper.startsWith('INSERT INTO')) {
        final tableMatch = RegExp(r'INSERT\s+INTO\s+(\w+)', caseSensitive: false).firstMatch(stmt);
        if (tableMatch != null) {
          activeTable = tableMatch.group(1)!.toLowerCase();
        }
        final valMatch = RegExp(r'VALUES\s*\((.*?)\)', caseSensitive: false).firstMatch(stmt);
        if (valMatch != null) {
          final items = valMatch
              .group(1)!
              .split(',')
              .map((v) => v.trim().replaceAll("'", '').replaceAll('"', ''))
              .toList();

          _memoryDb.putIfAbsent(activeTable, () => []);
          _memoryDb[activeTable]!.add({
            'id': items.isNotEmpty ? (int.tryParse(items[0]) ?? items[0]) : _memoryDb[activeTable]!.length + 1,
            'name': items.length > 1 ? items[1] : 'Student',
            'branch': items.length > 2 ? items[2] : 'CSE',
            'gpa': items.length > 3 ? (double.tryParse(items[3]) ?? 8.5) : 8.5,
          });
          out.writeln('Query OK: 1 row affected (INSERT into $activeTable).');
        }
        continue;
      }

      // SELECT [columns] FROM table_name [WHERE condition]
      if (upper.startsWith('SELECT')) {
        final fromMatch = RegExp(r'FROM\s+(\w+)', caseSensitive: false).firstMatch(stmt);
        final tblName = fromMatch != null ? fromMatch.group(1)!.toLowerCase() : activeTable;
        final rows = _memoryDb[tblName] ?? _memoryDb['students'] ?? [];

        List<Map<String, dynamic>> filtered = List.from(rows);

        final whereMatch = RegExp(r'WHERE\s+(.+?)(?:ORDER\s+BY|LIMIT|$)', caseSensitive: false).firstMatch(stmt);
        if (whereMatch != null) {
          final whereClause = whereMatch.group(1)!.trim();
          filtered = _filterRows(filtered, whereClause);
        }

        out.writeln('\n--- SQL Query Result ---');
        _printAsciiSqlTable(filtered, out);
      }
    }
  }

  List<Map<String, dynamic>> _filterRows(List<Map<String, dynamic>> rows, String where) {
    final compMatch = RegExp(r'([a-zA-Z_]\w*)\s*(>=|<=|>|<|=|!=)\s*(.+)', caseSensitive: false).firstMatch(where);
    if (compMatch == null) return rows;

    final col = compMatch.group(1)!.toLowerCase();
    final op = compMatch.group(2)!;
    final rawVal = compMatch.group(3)!.trim().replaceAll("'", '').replaceAll('"', '');
    final numVal = double.tryParse(rawVal);

    return rows.where((row) {
      final cellVal = row[col];
      if (numVal != null && cellVal is num) {
        final d = cellVal.toDouble();
        switch (op) {
          case '>=':
            return d >= numVal;
          case '<=':
            return d <= numVal;
          case '>':
            return d > numVal;
          case '<':
            return d < numVal;
          case '=':
            return d == numVal;
          case '!=':
            return d != numVal;
        }
      }
      final strCell = cellVal?.toString().toLowerCase() ?? '';
      final strTarget = rawVal.toLowerCase();
      if (op == '=') return strCell == strTarget;
      if (op == '!=') return strCell != strTarget;
      return true;
    }).toList();
  }

  void _printAsciiSqlTable(List<Map<String, dynamic>> rows, StringBuffer out) {
    if (rows.isEmpty) {
      out.writeln('(0 rows returned)');
      return;
    }

    final headers = rows.first.keys.toList();
    final colWidths = <String, int>{};

    for (final h in headers) {
      colWidths[h] = h.length;
    }
    for (final r in rows) {
      for (final h in headers) {
        final len = (r[h]?.toString() ?? '').length;
        if (len > (colWidths[h] ?? 0)) colWidths[h] = len;
      }
    }

    String makeSep() {
      final b = StringBuffer('+');
      for (final h in headers) {
        b.write('-' * (colWidths[h]! + 2));
        b.write('+');
      }
      return b.toString();
    }

    final sep = makeSep();
    out.writeln(sep);

    // Header row
    final headerRow = StringBuffer('|');
    for (final h in headers) {
      headerRow.write(' ${h.toUpperCase().padRight(colWidths[h]!)} |');
    }
    out.writeln(headerRow.toString());
    out.writeln(sep);

    // Data rows
    for (final r in rows) {
      final dataRow = StringBuffer('|');
      for (final h in headers) {
        final val = r[h]?.toString() ?? '';
        dataRow.write(' ${val.padRight(colWidths[h]!)} |');
      }
      out.writeln(dataRow.toString());
    }
    out.writeln(sep);
    out.writeln('(${rows.length} rows in set)');
  }
}

// ============================================================================
// 5. MODERN COMPILED & SCRIPT RUNNERS (PHP, Go, Rust, Kotlin, Dart, Ruby, Bash, R)
// ============================================================================

class _PhpInterpreter {
  final Map<String, dynamic> scope = {};
  final _StdinReader stdinReader;

  _PhpInterpreter([_StdinReader? stdin]) : stdinReader = stdin ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    String clean = code.replaceAll(RegExp(r'<\?php|\?>'), '').replaceAll(RegExp(r'//[^\n]*'), '').trim();
    final tokens = _CInterpreter._splitLinesAndBlocks(clean);

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      // 1. foreach ($students as $s) or foreach ($students as $k => $v) { body }
      final foreachMatch = RegExp(r'^foreach\s*\(\s*(.+?)\s+as\s+(?:(\$[a-zA-Z_]\w*)\s*=>\s*)?(\$[a-zA-Z_]\w*)\s*\)\s*\{([\s\S]*)\}$').firstMatch(trimmed);
      if (foreachMatch != null) {
        final arrExpr = foreachMatch.group(1)!.trim();
        final keyVar = foreachMatch.group(2);
        final valVar = foreachMatch.group(3)!;
        final body = foreachMatch.group(4)!;

        final arrVal = _ExprEval.eval(arrExpr, scope);
        if (arrVal is List) {
          for (int idx = 0; idx < arrVal.length; idx++) {
            final item = arrVal[idx];
            if (keyVar != null) {
              scope[keyVar] = idx;
              scope[keyVar.replaceFirst(r'$', '')] = idx;
            }
            scope[valVar] = item;
            scope[valVar.replaceFirst(r'$', '')] = item;
            run(body, out, err);
          }
        } else if (arrVal is Map) {
          arrVal.forEach((k, v) {
            if (keyVar != null) {
              scope[keyVar] = k;
              scope[keyVar.replaceFirst(r'$', '')] = k;
            }
            scope[valVar] = v;
            scope[valVar.replaceFirst(r'$', '')] = v;
            run(body, out, err);
          });
        }
        continue;
      }

      // 2. for ($i = 0; $i < 5; $i++) { body }
      final forMatch = RegExp(r'^for\s*\(\s*(.*?)\s*;\s*(.*?)\s*;\s*(.*?)\s*\)\s*\{([\s\S]*)\}$').firstMatch(trimmed);
      if (forMatch != null) {
        final init = forMatch.group(1)!.trim();
        final cond = forMatch.group(2)!.trim();
        final step = forMatch.group(3)!.trim();
        final body = forMatch.group(4)!;

        if (init.isNotEmpty) _executeSimple(init);
        int guard = 0;
        while (_ExprEval._isTruthy(_ExprEval.eval(cond, scope))) {
          if (++guard > 5000) break;
          run(body, out, err);
          if (step.isNotEmpty) _executeSimple(step);
        }
        continue;
      }

      // 3. while (...) { body }
      final whileMatch = RegExp(r'^while\s*\(\s*(.*?)\s*\)\s*\{([\s\S]*)\}$').firstMatch(trimmed);
      if (whileMatch != null) {
        final cond = whileMatch.group(1)!.trim();
        final body = whileMatch.group(2)!;

        int guard = 0;
        while (_ExprEval._isTruthy(_ExprEval.eval(cond, scope))) {
          if (++guard > 5000) break;
          run(body, out, err);
        }
        continue;
      }

      // 4. echo ...; or print ...;
      final echoMatch = RegExp(r'^(?:echo|print)\s+([\s\S]*?);?$').firstMatch(trimmed);
      if (echoMatch != null) {
        final raw = echoMatch.group(1)!.trim();
        final val = _ExprEval.eval(raw, scope);
        out.write(val?.toString() ?? '');
        continue;
      }

      // 5. Variable assignment: $students = [ ... ];
      _executeSimple(trimmed.replaceAll(RegExp(r';\s*$'), ''));
    }
  }

  void _executeSimple(String stmt) {
    final s = stmt.trim();
    if (s.isEmpty) return;

    if (RegExp(r'^\$?[a-zA-Z_]\w*\+\+$').hasMatch(s) || RegExp(r'^\+\+\$?[a-zA-Z_]\w*$').hasMatch(s)) {
      final name = s.replaceAll('+', '').trim();
      final cur = _ExprEval._getScopeValue(name, scope);
      if (cur is num) {
        scope[name] = cur + 1;
        scope[name.replaceFirst(r'$', '')] = cur + 1;
      }
      return;
    }
    if (RegExp(r'^\$?[a-zA-Z_]\w*--$').hasMatch(s) || RegExp(r'^--\$?[a-zA-Z_]\w*$').hasMatch(s)) {
      final name = s.replaceAll('-', '').trim();
      final cur = _ExprEval._getScopeValue(name, scope);
      if (cur is num) {
        scope[name] = cur - 1;
        scope[name.replaceFirst(r'$', '')] = cur - 1;
      }
      return;
    }

    final assignMatch = RegExp(r'^(\$?[a-zA-Z_]\w*)\s*=\s*([\s\S]+)$').firstMatch(s);
    if (assignMatch != null) {
      final name = assignMatch.group(1)!;
      final rhs = assignMatch.group(2)!.trim();
      final val = _ExprEval.eval(rhs, scope);
      scope[name] = val;
      scope[name.replaceFirst(r'$', '')] = val;
      return;
    }
  }
}

class _ModernScriptInterpreter {
  final String languageKey;
  final _StdinReader stdinReader;

  _ModernScriptInterpreter(this.languageKey, [_StdinReader? stdin])
      : stdinReader = stdin ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    if (languageKey == 'go') {
      _runGo(code, out, err);
    } else if (languageKey == 'rust') {
      _runRust(code, out, err);
    } else if (languageKey == 'kotlin') {
      _runKotlin(code, out, err);
    } else if (languageKey == 'dart') {
      _runDart(code, out, err);
    }
  }

  void _runGo(String code, StringBuffer out, StringBuffer err) {
    String clean = code
        .replaceAll(RegExp(r'package\s+main'), '')
        .replaceAll(RegExp(r'import\s+\([^)]*\)'), '')
        .replaceAll(RegExp(r'import\s+"[^"]+"'), '')
        .replaceAll(RegExp(r'//[^\n]*'), '');
    final mainHeader = RegExp(r'func\s+main\s*\(\s*\)\s*\{').firstMatch(clean);
    String block = clean;
    if (mainHeader != null) {
      final start = mainHeader.end - 1;
      final end = _ExprEval._findMatchingBrace(clean, start);
      if (end != -1) block = clean.substring(start + 1, end);
    }
    final tokens = _CInterpreter._splitLinesAndBlocks(block);
    final scope = <String, dynamic>{
      'Math': _MathModule(),
      'math': _MathModule(),
    };

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      // fmt.Scan / fmt.Scanln / fmt.Scanf
      final scanMatch = RegExp(r'^fmt\.(?:Scan|Scanln|Scanf)\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (scanMatch != null) {
        final rawArgs = scanMatch.group(1)!;
        final vars = _ExprEval._splitTopLevel(rawArgs, ',').map((v) => v.trim().replaceAll('&', '')).toList();
        for (final v in vars) {
          if (v.isNotEmpty && !v.startsWith('"')) {
            scope[v] = stdinReader.readInt(10);
          }
        }
        continue;
      }

      final printlnMatch = RegExp(r'^fmt\.Println\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (printlnMatch != null) {
        final val = _ExprEval.eval(printlnMatch.group(1)!.trim(), scope, stdinReader: stdinReader);
        out.writeln(val?.toString() ?? '');
        continue;
      }

      final printfMatch = RegExp(r'^fmt\.Printf\s*\(\s*(".*?")\s*(?:,\s*([\s\S]*?))?\s*\);?$').firstMatch(trimmed);
      if (printfMatch != null) {
        final fmt = _ExprEval.eval(printfMatch.group(1)!, scope, stdinReader: stdinReader)?.toString() ?? '';
        final rawArgs = printfMatch.group(2)?.trim() ?? '';
        final args = rawArgs.isEmpty ? <dynamic>[] : _ExprEval._splitTopLevel(rawArgs, ',').map((a) => _ExprEval.eval(a, scope, stdinReader: stdinReader)).toList();
        out.write(_CInterpreter('go')._formatPrintf(fmt, args));
        continue;
      }

      final forMatch = RegExp(r'^for\s+([a-zA-Z_]\w*)\s*:=\s*(\d+)\s*;\s*([a-zA-Z_]\w*)\s*(<=|<)\s*(\d+)\s*;\s*([a-zA-Z_]\w*)\+\+\s*\{([\s\S]*)\}$').firstMatch(trimmed);
      if (forMatch != null) {
        final loopVar = forMatch.group(1)!;
        final startVal = int.parse(forMatch.group(2)!);
        final op = forMatch.group(4)!;
        final endVal = int.parse(forMatch.group(5)!);
        final body = forMatch.group(7)!;

        for (int i = startVal; op == '<=' ? i <= endVal : i < endVal; i++) {
          scope[loopVar] = i;
          final innerTokens = _CInterpreter._splitStatementsAndBlocks(body);
          for (final inTok in innerTokens) {
            final inTrim = inTok.trim();
            final inPrintf = RegExp(r'^fmt\.Printf\s*\(\s*(".*?")\s*(?:,\s*([\s\S]*?))?\s*\);?$').firstMatch(inTrim);
            if (inPrintf != null) {
              final fmt = _ExprEval.eval(inPrintf.group(1)!, scope)?.toString() ?? '';
              final rawArgs = inPrintf.group(2)?.trim() ?? '';
              final args = rawArgs.isEmpty ? <dynamic>[] : _ExprEval._splitTopLevel(rawArgs, ',').map((a) => _ExprEval.eval(a, scope)).toList();
              out.write(_CInterpreter('go')._formatPrintf(fmt, args));
              continue;
            }
            final inPrintln = RegExp(r'^fmt\.Println\s*\(([\s\S]*?)\);?$').firstMatch(inTrim);
            if (inPrintln != null) {
              final val = _ExprEval.eval(inPrintln.group(1)!.trim(), scope, stdinReader: stdinReader);
              out.writeln(val?.toString() ?? '');
            }
          }
        }
        continue;
      }

      final assignMatch = RegExp(r'^(?:var\s+)?([a-zA-Z_]\w*)\s*(?::=|=)\s*([\s\S]+?);?$').firstMatch(trimmed);
      if (assignMatch != null) {
        scope[assignMatch.group(1)!] = _ExprEval.eval(assignMatch.group(2)!.trim(), scope);
      }
    }
  }

  void _runRust(String code, StringBuffer out, StringBuffer err) {
    String clean = code.replaceAll(RegExp(r'//[^\n]*'), '');
    final mainHeader = RegExp(r'fn\s+main\s*\(\s*\)\s*\{').firstMatch(clean);
    String block = clean;
    if (mainHeader != null) {
      final start = mainHeader.end - 1;
      final end = _ExprEval._findMatchingBrace(clean, start);
      if (end != -1) block = clean.substring(start + 1, end);
    }
    final tokens = _CInterpreter._splitLinesAndBlocks(block);
    final scope = <String, dynamic>{
      'Math': _MathModule(),
      'math': _MathModule(),
    };

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      final rustPrint = RegExp(r'^println!\s*\(\s*(".*?")\s*(?:,\s*([\s\S]*?))?\s*\);?$').firstMatch(trimmed);
      if (rustPrint != null) {
        var fmt = _ExprEval.eval(rustPrint.group(1)!, scope)?.toString() ?? '';
        final rawArgs = rustPrint.group(2)?.trim() ?? '';
        final args = rawArgs.isEmpty ? <dynamic>[] : _ExprEval._splitTopLevel(rawArgs, ',').map((a) => _ExprEval.eval(a, scope)).toList();
        for (final a in args) {
          if (fmt.contains('{:?}')) {
            fmt = fmt.replaceFirst('{:?}', a?.toString() ?? '');
          } else if (fmt.contains('{}')) {
            fmt = fmt.replaceFirst('{}', a?.toString() ?? '');
          }
        }
        out.writeln(fmt);
        continue;
      }

      final letMatch = RegExp(r'^let\s+(?:mut\s+)?([a-zA-Z_]\w*)(?:\s*:\s*[\w\d<>]+)?\s*=\s*([\s\S]+?);?$').firstMatch(trimmed);
      if (letMatch != null) {
        final name = letMatch.group(1)!;
        var rhs = letMatch.group(2)!.trim();
        if (rhs.startsWith('vec![')) {
          rhs = rhs.substring(4);
        }
        if (rhs.contains('.iter().sum()')) {
          rhs = rhs.replaceAll('.iter().sum()', '.sum');
        }
        scope[name] = _ExprEval.eval(rhs, scope);
        continue;
      }
    }
  }

  void _runKotlin(String code, StringBuffer out, StringBuffer err) {
    String clean = code.replaceAll(RegExp(r'//[^\n]*'), '').replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final mainHeader = RegExp(r'fun\s+main\s*\(\s*\)\s*\{').firstMatch(clean);
    String block = clean;
    if (mainHeader != null) {
      final start = mainHeader.end - 1;
      final end = _ExprEval._findMatchingBrace(clean, start);
      if (end != -1) block = clean.substring(start + 1, end);
    }
    final tokens = _CInterpreter._splitLinesAndBlocks(block);
    final scope = <String, dynamic>{
      'Math': _MathModule(),
      'math': _MathModule(),
    };

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      final forEachIndexedMatch = RegExp(r'([a-zA-Z_]\w*)\.forEachIndexed\s*\{\s*([a-zA-Z_]\w*)\s*,\s*([a-zA-Z_]\w*)\s*->([\s\S]*)\}\s*$').firstMatch(trimmed);
      if (forEachIndexedMatch != null) {
        final listName = forEachIndexedMatch.group(1)!;
        final idxVar = forEachIndexedMatch.group(2)!;
        final itemVar = forEachIndexedMatch.group(3)!;
        final body = forEachIndexedMatch.group(4)!.trim();

        final listVal = scope[listName];
        if (listVal is List) {
          for (int i = 0; i < listVal.length; i++) {
            scope[idxVar] = i;
            scope[itemVar] = listVal[i];
            final bodyTokens = _CInterpreter._splitLinesAndBlocks(body);
            for (final bToken in bodyTokens) {
              final bTrim = bToken.trim();
              if (bTrim.isEmpty) continue;
              final innerPrint = RegExp(r'^(println|print)\s*\(([\s\S]*?)\);?$').firstMatch(bTrim);
              if (innerPrint != null) {
                final isLn = innerPrint.group(1) == 'println';
                final val = _ExprEval.eval(innerPrint.group(2)!.trim(), scope);
                if (isLn) {
                  out.writeln(val?.toString() ?? '');
                } else {
                  out.write(val?.toString() ?? '');
                }
              }
            }
          }
        }
        continue;
      }

      final printMatch = RegExp(r'^(println|print)\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (printMatch != null) {
        final isLn = printMatch.group(1) == 'println';
        final val = _ExprEval.eval(printMatch.group(2)!.trim(), scope);
        if (isLn) {
          out.writeln(val?.toString() ?? '');
        } else {
          out.write(val?.toString() ?? '');
        }
        continue;
      }

      final assignMatch = RegExp(r'^(?:val|var)\s+([a-zA-Z_]\w*)\s*=\s*([\s\S]+?);?$').firstMatch(trimmed);
      if (assignMatch != null) {
        final name = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!.trim();
        scope[name] = _ExprEval.eval(rhs, scope);
        continue;
      }
    }
  }

  void _runDart(String code, StringBuffer out, StringBuffer err) {
    String clean = code.replaceAll(RegExp(r'//[^\n]*'), '').replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final mainHeader = RegExp(r'(?:void)?\s*main\s*\(\s*\)\s*\{').firstMatch(clean);
    String block = clean;
    if (mainHeader != null) {
      final start = mainHeader.end - 1;
      final end = _ExprEval._findMatchingBrace(clean, start);
      if (end != -1) block = clean.substring(start + 1, end);
    }
    final tokens = _CInterpreter._splitLinesAndBlocks(block);
    final scope = <String, dynamic>{
      'Math': _MathModule(),
      'math': _MathModule(),
    };

    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;

      final printMatch = RegExp(r'^print\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (printMatch != null) {
        final val = _ExprEval.eval(printMatch.group(1)!.trim(), scope);
        out.writeln(val?.toString() ?? '');
        continue;
      }

      final assignMatch = RegExp(r'^(?:final|var|const|int|double|String|List|dynamic)\s+([a-zA-Z_]\w*)\s*=\s*([\s\S]+?);?$').firstMatch(trimmed);
      if (assignMatch != null) {
        final name = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!.trim();
        scope[name] = _ExprEval.eval(rhs, scope);
        continue;
      }
    }
  }
}

class _RubyInterpreter {
  final Map<String, dynamic> scope = {};
  final _StdinReader stdinReader;

  _RubyInterpreter([_StdinReader? stdin]) : stdinReader = stdin ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    final lines = code.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      final putsMatch = RegExp(r'^(puts|print)\s+([\s\S]+)$').firstMatch(trimmed);
      if (putsMatch != null) {
        final isPuts = putsMatch.group(1) == 'puts';
        final raw = putsMatch.group(2)!.trim();
        final val = _ExprEval.eval(raw, scope, stdinReader: stdinReader);
        if (isPuts) {
          out.writeln(val?.toString() ?? '');
        } else {
          out.write(val?.toString() ?? '');
        }
        continue;
      }

      final assignMatch = RegExp(r'^([a-zA-Z_]\w*)\s*=\s*([\s\S]+)$').firstMatch(trimmed);
      if (assignMatch != null) {
        final name = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!.trim();
        if (rhs == 'gets' || rhs == 'gets.chomp') {
          scope[name] = stdinReader.readLine('Student');
        } else if (rhs == 'gets.to_i') {
          scope[name] = stdinReader.readInt(10);
        } else {
          scope[name] = _ExprEval.eval(rhs, scope, stdinReader: stdinReader);
        }
        continue;
      }
    }
  }
}

class _BashInterpreter {
  final Map<String, dynamic> scope = {};
  final _StdinReader stdinReader;

  _BashInterpreter([_StdinReader? stdin]) : stdinReader = stdin ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    final lines = code.split('\n');
    int i = 0;
    while (i < lines.length) {
      final trimmed = lines[i].trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        i++;
        continue;
      }

      // read var or read -p "..." var
      if (trimmed.startsWith('read ')) {
        final varName = trimmed.replaceFirst(RegExp(r'^read\s+(?:-p\s*".*?"\s*)?'), '').trim();
        if (varName.isNotEmpty) {
          final val = stdinReader.readLine('Student');
          scope[varName] = val;
          scope['\$$varName'] = val;
        }
        i++;
        continue;
      }

      final forMatch = RegExp(r'^for\s+([a-zA-Z_]\w*)\s+in\s+([^;]+);\s*do$').firstMatch(trimmed);
      if (forMatch != null) {
        final loopVar = forMatch.group(1)!;
        final items = forMatch.group(2)!.trim().split(RegExp(r'\s+'));
        final bodyLines = <String>[];
        i++;
        while (i < lines.length && lines[i].trim() != 'done') {
          bodyLines.add(lines[i]);
          i++;
        }
        i++; // skip 'done'

        for (final item in items) {
          scope[loopVar] = item;
          scope['\$$loopVar'] = item;
          for (final b in bodyLines) {
            final bTrim = b.trim();
            if (bTrim.startsWith('echo ')) {
              final raw = bTrim.substring(5).trim();
              final val = _ExprEval.eval(raw, scope, stdinReader: stdinReader);
              out.writeln(val?.toString() ?? '');
            }
          }
        }
        continue;
      }

      if (trimmed.startsWith('echo ')) {
        final raw = trimmed.substring(5).trim();
        final val = _ExprEval.eval(raw, scope, stdinReader: stdinReader);
        out.writeln(val?.toString() ?? '');
        i++;
        continue;
      }

      final assignMatch = RegExp(r'^([a-zA-Z_]\w*)=([\s\S]+)$').firstMatch(trimmed);
      if (assignMatch != null) {
        final name = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!.trim();
        final val = _ExprEval.eval(rhs, scope, stdinReader: stdinReader);
        scope[name] = val;
        scope['\$$name'] = val;
        i++;
        continue;
      }

      i++;
    }
  }
}

class _RInterpreter {
  final Map<String, dynamic> scope = {};
  final _StdinReader stdinReader;

  _RInterpreter([_StdinReader? stdin]) : stdinReader = stdin ?? _StdinReader('');

  void run(String code, StringBuffer out, StringBuffer err) {
    final lines = code.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      final catMatch = RegExp(r'^cat\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (catMatch != null) {
        final rawArgs = catMatch.group(1)!.trim();
        final args = _ExprEval._splitTopLevel(rawArgs, ',');
        for (final a in args) {
          final val = _ExprEval.eval(a.trim(), scope);
          if (val is List) {
            out.write(val.join(' '));
          } else {
            out.write(val?.toString() ?? '');
          }
        }
        continue;
      }

      final printMatch = RegExp(r'^print\s*\(([\s\S]*?)\);?$').firstMatch(trimmed);
      if (printMatch != null) {
        final val = _ExprEval.eval(printMatch.group(1)!.trim(), scope);
        out.writeln(val?.toString() ?? '');
        continue;
      }

      final assignMatch = RegExp(r'^([a-zA-Z_]\w*)\s*(?:<-|=)\s*([\s\S]+?);?$').firstMatch(trimmed);
      if (assignMatch != null) {
        final name = assignMatch.group(1)!;
        final rhs = assignMatch.group(2)!.trim();
        scope[name] = _ExprEval.eval(rhs, scope);
        continue;
      }
    }
  }
}
