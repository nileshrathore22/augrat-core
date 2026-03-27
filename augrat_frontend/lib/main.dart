import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';
import 'services/websocket_service.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/darcula.dart';

void main() {
  runApp(const AugratApp());
}

class AugratApp extends StatelessWidget {
  const AugratApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AUGRAT Engine',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme.apply(bodyColor: Colors.white)),
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF10B981),
          secondary: const Color(0xFF3B82F6),
          surface: Colors.white.withOpacity(0.05),
        ),
      ),
      home: const AuthScreen(),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({Key? key}) : super(key: key);

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final ApiService api = ApiService();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    setState(() => _isLoading = true);
    bool success = await api.login(_usernameController.text, _passwordController.text);
    if (!success) {
      // Try resolving by registering them automatically if dev mode
      await api.register(_usernameController.text, _passwordController.text);
      success = await api.login(_usernameController.text, _passwordController.text);
    }
    
    setState(() => _isLoading = false);
    if (success) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Authentication Failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(top: -100, left: -200, child: _GlowBall(color: Colors.blue.withOpacity(0.4))),
          Positioned(bottom: -150, right: -100, child: _GlowBall(color: const Color(0xFF10B981).withOpacity(0.4))),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, size: 60, color: Color(0xFF10B981)),
                      const SizedBox(height: 20),
                      Text("AUGRAT Core", style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text("Enterprise Code Engine", style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 40),
                      TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          hintText: 'Username',
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading ? null : _login,
                          child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('ACCESS TERMINAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _api = ApiService();
  WebSocketService? _webSocketService;

  String statusStr = "READY";
  List<String> logs = ["System Operational.", "Waiting for compilation trigger..."];
  String? finalCode;

  void triggerGeneration() async {
    setState(() {
      statusStr = "INITIALIZING";
      logs = ["Triggering backend code generator..."];
      finalCode = null;
    });

    try {
      String jobId = await _api.submitGenerationJob(
        packageName: "com.example.enterprise",
        className: "NetworkManager",
        bugs: [{"nameOfBug": "MemoryLeakHashMap", "typeOfBug": "MEMORY"}]
      );

      _webSocketService = WebSocketService(
        jobId: jobId,
        onMessageReceived: (data) {
          setState(() {
            statusStr = data['status'];
            logs.add(">> [${data['status']}] Updating application AST...");
            if (data['status'] == 'COMPLETED') {
               finalCode = data['generatedCode'];
               logs.add(">> SUCCESS: Compilation completed in ${data['durationMs']}ms.");
            } else if (data['status'] == 'FAILED') {
               logs.add(">> ERROR: ${data['errorMessage']}");
            }
          });
        }
      );
      _webSocketService!.connect();
    } catch (e) {
      setState(() { logs.add("Failed to start job: $e"); statusStr = "ERROR"; });
    }
  }

  @override
  void dispose() {
    _webSocketService?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.bolt, color: Colors.green),
            const SizedBox(width: 10),
            Text("AUGRAT TERMINAL", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () async {
            await _api.clearAuth();
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
          })
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 250,
            color: Colors.black12,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("CONTROLS", style: TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 2)),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Icons.play_arrow, color: Colors.green),
                  title: const Text("Generate Bug"),
                  tileColor: Colors.white.withOpacity(0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  onTap: triggerGeneration,
                )
              ],
            ),
          ),
          // Main Panel
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("CONNECTION STATUS", style: GoogleFonts.outfit(color: Colors.white54)),
                        Row(
                          children: [
                            Container(
                              width: 10, height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: statusStr == 'FAILED' ? Colors.red : (statusStr == 'COMPLETED' ? Colors.blue : Colors.green)
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(statusStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Terminal Box
                  Expanded(
                    flex: 1,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24)
                      ),
                      child: ListView.builder(
                        itemCount: logs.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(logs[index], style: GoogleFonts.firaCode(color: Colors.greenAccent, fontSize: 13)),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Syntax Highlighter Box
                  if (finalCode != null)
                    Expanded(
                      flex: 2,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2B2B2B),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)]
                        ),
                        child: SingleChildScrollView(
                          child: HighlightView(
                            finalCode!,
                            language: 'java',
                            theme: darculaTheme,
                            padding: const EdgeInsets.all(12),
                            textStyle: GoogleFonts.firaCode(fontSize: 14),
                          ),
                        ),
                      )
                    )
                ],
              ),
            ),
          )
        ],
      )
    );
  }
}

class _GlowBall extends StatelessWidget {
  final Color color;
  const _GlowBall({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 400, height: 400,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(blurRadius: 100, color: color, spreadRadius: 50)]
      ),
    );
  }
}
