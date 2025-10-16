import 'package:flutter/material.dart';
import 'package:live_stream_app/watch_page.dart';
import 'package:media_kit/media_kit.dart';
import 'streampage.dart'; // your existing streaming page

 void main() {
   WidgetsFlutterBinding.ensureInitialized();   
 MediaKit.ensureInitialized(); // <--- REQUIRED   

runApp(MyApp());

    }



class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter WebRTC Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
    child: const Text('Start Stream'),
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PublisherPage  (
           
          ),
        ),
      );
    },
  ),
            const SizedBox(height: 20),
            ElevatedButton(
              child: const Text('Watch Streams'),
              onPressed: () {
                Navigator.push(
                  context,
MaterialPageRoute(
  builder: (context) => ViewerPage(
    //streamUrl: "http://192.168.1.4:8080/hls/stream/index.m3u8",
  ),
)                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
