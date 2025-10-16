import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;

class PublisherPage extends StatefulWidget {
  const PublisherPage({Key? key}) : super(key: key);

  @override
  State<PublisherPage> createState() => _PublisherPageState();
}

class _PublisherPageState extends State<PublisherPage> {
  Room? _room;
  LocalVideoTrack? _cameraTrack;
  bool _connected = false;

  // User + server configuration
  final String userId = '564huigy';
  final String liveKitServer = 'ws://20.199.160.198:7880';
  final String tokenServerUrl = 'http://20.199.160.198:3000'; // Express token server
  final String backendBaseUrl = 'http://20.199.160.198:3000'; // NestJS backend

  @override
  void initState() {
    super.initState();
    _initLiveKit();
  }

  Future<void> _initLiveKit() async {
    // 🔹 Request camera + mic permissions
    final statuses = await [Permission.camera, Permission.microphone].request();
    if (statuses[Permission.camera] != PermissionStatus.granted ||
        statuses[Permission.microphone] != PermissionStatus.granted) {
      debugPrint('❌ Permissions not granted');
      return;
    }

    // 🔹 Initialize LiveKit SDK
    await LiveKitClient.initialize();

    // 🔹 Create a new room instance
    final room = Room();
    setState(() => _room = room);

    // Generate a unique room name for this user's stream
    final roomName = 'stream_$userId';

    // 🔹 Fetch token from your token server
    final tokenResponse = await http.get(
      Uri.parse('$tokenServerUrl/token?identity=$userId&roomName=$roomName'),
    );

    if (tokenResponse.statusCode != 200) {
      debugPrint('❌ Failed to fetch token: ${tokenResponse.body}');
      return;
    }

    final token = jsonDecode(tokenResponse.body)['token'];
    if (token == null || token.isEmpty) {
      debugPrint('❌ Token is empty');
      return;
    }

    try {
      // 🔹 Connect to the LiveKit room
      await room.connect(
        liveKitServer,
        token,
        roomOptions: const RoomOptions(adaptiveStream: true),
      );

      // 🔹 Create camera + microphone tracks
      final cameraTrack = await LocalVideoTrack.createCameraTrack();
      final audioTrack = await LocalAudioTrack.create();

      // 🔹 Publish the tracks to LiveKit
      await room.localParticipant?.publishVideoTrack(cameraTrack);
      await room.localParticipant?.publishAudioTrack(audioTrack);

      // 🔹 Update UI
      setState(() {
        _cameraTrack = cameraTrack;
        _connected = true;
      });

      debugPrint('✅ Connected to LiveKit and started streaming');

      // 🔹 Notify your NestJS backend that this user started a stream
      final eventResponse = await http.post(
        Uri.parse('$backendBaseUrl/events/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "title": "Live Stream by $userId",
          "description": "User $userId is live now!",
          "type": "public",
          "participants": [],
          "isLive": true,
          "streamUrl": roomName,
        }),
      );

      // 🔹 Handle backend response
      if (eventResponse.statusCode == 200 || eventResponse.statusCode == 201) {

        final responseData = jsonDecode(eventResponse.body);
        print(responseData);
        // Assuming your NestJS `createEvent` returns the ID directly (e.g. `"abc123"`)
        final String streamId = responseData is String
            ? responseData
            : (responseData['id'] ?? responseData['eventId'] ?? 'unknown');

        debugPrint('✅ Stream registered successfully. Stream ID: $streamId');

        // 🔹 Optionally store it for later use
        // SharedPreferences prefs = await SharedPreferences.getInstance();
        // await prefs.setString('streamId', streamId);
      } else {
        debugPrint(
          '⚠️ Failed to register stream: ${eventResponse.statusCode} - ${eventResponse.body}',
        );
      }
    } catch (e) {
      debugPrint('❌ Error connecting to LiveKit: $e');
    }
  }

  @override
  void dispose() {
    _cameraTrack?.dispose();
    _room?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Live Publisher'),
        backgroundColor: Colors.black,
      ),
      body: Center(
        child: _connected
            ? Stack(
                children: [
                  Positioned.fill(child: VideoTrackRenderer(_cameraTrack!)),
                  const Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text(
                        "🔴 LIVE",
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : const Center(
                child: CircularProgressIndicator(color: Colors.red),
              ),
      ),
    );
  }
}
