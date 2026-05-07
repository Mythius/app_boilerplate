import 'package:flutter/material.dart';
import 'screens/basic_inputs_screen.dart';
import 'screens/date_time_screen.dart';
import 'screens/media_screen.dart';
import 'screens/map_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BoilderPlate App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 0, 115, 255),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 0, 115, 255),
          foregroundColor: Colors.white, // title/icon color
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _demos = [
    _Demo(
      title: 'Basic Inputs',
      subtitle: 'Text, checkbox, radio, switch, slider, dropdown',
      icon: Icons.input,
      color: Color.fromARGB(255, 17, 0, 255),
      screen: BasicInputsScreen(),
    ),
    _Demo(
      title: 'Date & Time',
      subtitle: 'Date picker, time picker, date range',
      icon: Icons.calendar_month,
      color: Colors.teal,
      screen: DateTimeScreen(),
    ),
    _Demo(
      title: 'Photo & Video',
      subtitle: 'Camera capture and gallery picker',
      icon: Icons.camera_alt,
      color: Colors.orange,
      screen: MediaScreen(),
    ),
    _Demo(
      title: 'Pin Drop Map',
      subtitle: 'Tap to drop a pin on an interactive map',
      icon: Icons.map,
      color: Colors.green,
      screen: MapScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Boilerplate App'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _demos.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final demo = _demos[i];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: demo.color.withAlpha(30),
                child: Icon(demo.icon, color: demo.color),
              ),
              title: Text(
                demo.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(demo.subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => demo.screen),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Demo {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget screen;

  const _Demo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.screen,
  });
}
