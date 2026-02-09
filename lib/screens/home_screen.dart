import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:finchat_analyzer/providers/auth_provider.dart';
import 'package:finchat_analyzer/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<FileObject> _files = [];
  bool _isLoading = true;
  final TextEditingController _questionController = TextEditingController();
  String _answer = '';
  bool _isAnswering = false;
  bool _isIndexing = false;
  String _indexingStatus = '';
  List<Map<String, String>> _chatHistory = [];
  bool _showChatHistory = false;
  
  final String _serverUrl = 'http://10.0.2.2:3000'; // For Android emulator

  @override
  void initState() {
    super.initState();
    _fetchFiles();
  }

  Future<void> _fetchFiles() async {
    try {
      final List<FileObject> objects = await Supabase.instance.client.storage
          .from('FinChat')
          .list(path: 'user_docs');

      setState(() {
        _files = objects
            .where((file) => file.name != '.emptyFolderPlaceholder')
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching files: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndUploadFiles() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        for (var platformFile in result.files) {
          final file = File(platformFile.path!);
          final path = 'user_docs/${platformFile.name}';

          setState(() {
            _indexingStatus = 'Uploading ${platformFile.name}...';
          });

          await Supabase.instance.client.storage
              .from('FinChat')
              .upload(path, file, fileOptions: const FileOptions(upsert: true));

          final String publicUrl = Supabase.instance.client.storage
              .from('FinChat')
              .getPublicUrl('user_docs/${platformFile.name}');

          await _indexPdf(publicUrl, platformFile.name);
        }
        await _fetchFiles();
      }
    } catch (e) {
      _showErrorSnackbar('Error uploading file: $e');
    } finally {
      setState(() {
        _indexingStatus = '';
      });
    }
  }

  Future<void> _indexPdf(String pdfUrl, String fileName) async {
    setState(() {
      _isIndexing = true;
    });

    try {
      final response = await http.post(
        Uri.parse('$_serverUrl/api/index'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'pdfUrl': pdfUrl}),
      );

      if (response.statusCode == 200) {
        _showSuccessSnackbar('✅ $fileName indexed successfully!');
      } else {
        _showErrorSnackbar('❌ Failed to index $fileName');
      }
    } catch (e) {
      _showErrorSnackbar('❌ Error indexing: Check server connection');
    } finally {
      setState(() {
        _isIndexing = false;
      });
    }
  }

  Future<void> _askQuestion() async {
    if (_questionController.text.isEmpty) return;

    final question = _questionController.text;
    _questionController.clear();

    setState(() {
      _chatHistory.add({'role': 'user', 'message': question});
      _isAnswering = true;
      _answer = '';
    });

    try {
      final response = await http.post(
        Uri.parse('$_serverUrl/api/finchat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'question': question,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _answer = data['answer'];
          _chatHistory.add({'role': 'assistant', 'message': data['answer']});
        });
      } else {
        setState(() {
          _answer = 'Error: ${response.statusCode}';
          _chatHistory.add({'role': 'assistant', 'message': 'Error occurred'});
        });
      }
    } catch (e) {
      setState(() {
        _answer = 'Connection error: $e';
        _chatHistory.add({'role': 'assistant', 'message': 'Connection error'});
      });
    } finally {
      setState(() {
        _isAnswering = false;
      });
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _signOut() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            elevation: 0,
            floating: true,
            pinned: true,
            snap: true,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primary,
                        Theme.of(context).colorScheme.primary.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.analytics_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'FinChat Analyzer',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _showChatHistory = !_showChatHistory;
                  });
                },
                icon: Icon(
                  _showChatHistory ? Icons.list_alt : Icons.chat_bubble_outline,
                  color: Theme.of(context).colorScheme.onBackground,
                ),
              ),
              IconButton(
                onPressed: _signOut,
                icon: Icon(
                  Icons.logout_rounded,
                  color: Theme.of(context).colorScheme.onBackground,
                ),
              ),
            ],
          ),

          // Main Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          Theme.of(context).colorScheme.primary.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📊 Financial Document Analyzer',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Upload PDFs and ask questions about your financial documents',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context)
                                .colorScheme
                                .onBackground
                                .withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Chat Section
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.chat_rounded, size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                'Ask a Question',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              if (_chatHistory.isNotEmpty)
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _chatHistory.clear();
                                      _answer = '';
                                    });
                                  },
                                  child: const Text('Clear History'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _questionController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'e.g., What are the key financial trends in Q3?',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor:
                                  Theme.of(context).colorScheme.surface,
                              suffixIcon: IconButton(
                                icon: _isAnswering
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded),
                                onPressed: _isAnswering ? null : _askQuestion,
                              ),
                            ),
                            onSubmitted: (_) => _askQuestion(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Answer Section
                  if (_answer.isNotEmpty)
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'AI Response',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.copy_rounded),
                                  onPressed: () {
                                    Clipboard.setData(
                                        ClipboardData(text: _answer));
                                    _showSuccessSnackbar('Copied to clipboard');
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _answer,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Files Section Header
                  Row(
                    children: [
                      const Icon(Icons.folder_open_rounded, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Uploaded Documents',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_files.length} files',
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onBackground
                              .withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Files Grid
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_files.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.folder_open_rounded,
                            size: 64,
                            color: Theme.of(context)
                                .colorScheme
                                .onBackground
                                .withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No documents yet',
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Upload PDFs to start analyzing',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onBackground
                                  .withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: _files.length,
                      itemBuilder: (context, index) {
                        final file = _files[index];
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.picture_as_pdf_rounded,
                                    color: Colors.red,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  file.name.length > 20
                                      ? '${file.name.substring(0, 20)}...'
                                      : file.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${(file.metadata?['size'] / 1024).toStringAsFixed(1)} KB',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onBackground
                                        .withOpacity(0.6),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Indexed ✓',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),

      // Floating Action Button
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _pickAndUploadFiles,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          icon: _isIndexing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.upload_rounded),
          label: const Text('Upload PDF'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}