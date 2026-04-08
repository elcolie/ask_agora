import 'dart:async';
import 'dart:convert';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/environment.dart';

void main() => runApp(const MyApp());

// Fill in the app ID obtained from Agora Console
const appId = "";
// Channel name to join
const channel = "FlingingDjango";

// Main App Widget
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: _MainScreen(),
    );
  }
}

// Voice call Screen Widget
class _MainScreen extends StatefulWidget {
  const _MainScreen({Key? key}) : super(key: key);

  @override
  _MainScreenScreenState createState() => _MainScreenScreenState();
}

class _MainScreenScreenState extends State<_MainScreen> {
  late RtcEngine _engine;
  int? _remoteUid;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startVoiceCalling();
  }

  // Fetch Agora token + uid from backend
  Future<Map<String, dynamic>> _fetchAgoraToken() async {
    final prefs = await SharedPreferences.getInstance();
    final authToken = prefs.getString('mp_key');
    if (authToken == null || authToken.isEmpty) {
      throw Exception('Not logged in. Please login first.');
    }

    final endpoint = Environment.agoraTokenEndpoint;
    final response = await http.post(
      Uri.parse(endpoint),
      headers: {
        'Authorization': 'Token $authToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'channelName': channel}),
    );

    debugPrint('[AgoraSample] Token response status: ${response.statusCode}');
    debugPrint('[AgoraSample] Token response body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final token = payload['agora_token'] ?? payload['token'];
      final uid = payload['uid'] ?? payload['agora_uid'];
      if (token == null || uid == null) {
        throw Exception('Missing agora_token or uid in response: ${response.body}');
      }
      return {
        'token': (token as String).replaceAll(RegExp(r'\s+'), ''),
        'uid': uid is int ? uid : int.parse(uid.toString()),
      };
    }
    throw Exception('Failed to fetch token (${response.statusCode}): ${response.body}');
  }

  // Initializes Agora SDK
  Future<void> _startVoiceCalling() async {
    try {
      await _requestPermissions();
      final credentials = await _fetchAgoraToken();
      await _initializeAgoraVoiceSDK();
      _setupEventHandlers();
      await _joinChannel(
        token: credentials['token'] as String,
        uid: credentials['uid'] as int,
      );
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('[AgoraSample] Error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  // Requests microphone permission
  Future<void> _requestPermissions() async {
    await [Permission.microphone].request();
  }

  // Set up the Agora RTC engine instance
  Future<void> _initializeAgoraVoiceSDK() async {
    _engine = createAgoraRtcEngine();
    await _engine.initialize(const RtcEngineContext(
      appId: appId,
      channelProfile: ChannelProfileType.channelProfileCommunication,
    ));
    await _engine.enableAudio();
    await _engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
  }

  // Register an event handler for Agora RTC
  void _setupEventHandlers() {
    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          debugPrint("Local user ${connection.localUid} joined");
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          debugPrint("Remote user $remoteUid joined");
          setState(() {
            _remoteUid = remoteUid;
          });
        },
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          debugPrint("Remote user $remoteUid left");
          setState(() {
            _remoteUid = null;
          });
        },
      ),
    );
  }

  // Join a channel with token fetched from backend
  Future<void> _joinChannel({required String token, required int uid}) async {
    print('Joining with uid: $uid'); // ← ดูว่า 2 เครื่อง uid ต่างกันไหม
    print('Joining channel: $channel');
    await _engine.joinChannel(
      token: token,
      channelId: channel,
      options: const ChannelMediaOptions(
        autoSubscribeAudio: true,
        publishMicrophoneTrack: true,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
      uid: uid,
    );
  }

  @override
  void dispose() {
    _cleanupAgoraEngine();
    super.dispose();
  }

  Future<void> _cleanupAgoraEngine() async {
    await _engine.leaveChannel();
    await _engine.release();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agora Voice Call',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Agora Voice Call'),
        ),
        body: Center(
          child: _isLoading
              ? const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Fetching token from server...'),
            ],
          )
              : _errorMessage != null
              ? Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    _startVoiceCalling();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
              : Text(
            _remoteUid != null
                ? "Remote user $_remoteUid joined"
                : "Waiting for remote user...",
            style: const TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}