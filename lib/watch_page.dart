import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:http/http.dart' as http;

class ViewerPage extends StatefulWidget {
  const ViewerPage({Key? key}) : super(key: key);

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  Room? _room;
  bool _connected = false;
  final List<RemoteVideoTrack> _videoTracks = [];

  // Hard-coded test values
  final String roomName = 'stream_564huigy';
  final String viewerId = 'viewer1';
  final String liveKitServer = 'ws://20.199.160.198:7880';
  final String tokenServer = 'http://20.199.160.198:3000';

  @override
  void initState() {
    super.initState();
    _initViewer();
  }

  Future<void> _initViewer() async {
    final room = Room();
    setState(() => _room = room);

    // Fetch access token
    final response = await http.get(
      Uri.parse('$tokenServer/token?identity=$viewerId&roomName=$roomName'),
    );

    if (response.statusCode != 200) {
      debugPrint('❌ Failed to fetch token: ${response.body}');
      return;
    }

    final token = jsonDecode(response.body)['token'];
    if (token == null || token.isEmpty) {
      debugPrint('❌ Token is empty');
      return;
    }

    // Listen to room events
    room.events.listen((event) {
      if (event is TrackSubscribedEvent && event.track is RemoteVideoTrack) {
        _addTrack(event.track as RemoteVideoTrack);
      } else if (event is TrackUnsubscribedEvent && event.track is RemoteVideoTrack) {
        _removeTrack(event.track as RemoteVideoTrack);
      }
    });

    try {
      await room.connect(liveKitServer, token);
      setState(() => _connected = true);
    } catch (e) {
      debugPrint('❌ Error connecting to LiveKit: $e');
    }
  }

  void _addTrack(RemoteVideoTrack track) {
    if (!_videoTracks.contains(track)) {
      setState(() {
        _videoTracks.add(track);
        
      });
    }
  }

  void _removeTrack(RemoteVideoTrack track) {
    setState(() {
      _videoTracks.remove(track);
    });
  }

  @override
  void dispose() {
    _room?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Live Viewer'),
        backgroundColor: Colors.black,
      ),
      body: _connected
          ? _videoTracks.isNotEmpty
              ? Stack(
                  children: _videoTracks
                      .map((track) => Positioned.fill(child: VideoTrackRenderer(track)))
                      .toList(),
                )
              : const Center(
                  child: Text(
                    'Waiting for stream...',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                )
          : const Center(
              child: CircularProgressIndicator(color: Colors.red),
            ),
    );
  }
}
