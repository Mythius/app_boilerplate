import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  final _picker = ImagePicker();
  XFile? _photo;
  Uint8List? _photoBytes;
  XFile? _video;

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() { _photo = file; _photoBytes = bytes; });
    final ok = await ApiService.postFile(file);
    if (mounted) ApiService.showResult(context, ok, 'photo');
  }

  Future<void> _pickVideo(ImageSource source) async {
    final file = await _picker.pickVideo(source: source);
    if (file == null || !mounted) return;
    setState(() => _video = file);
    final ok = await ApiService.postFile(file);
    if (mounted) ApiService.showResult(context, ok, 'video');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Photo & Video')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Photo', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Icon(Icons.photo_library), SizedBox(width: 8), Text('Gallery')],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                _photoBytes!,
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 4),
            Text(_photo!.name, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          ] else
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Text('No photo selected')),
            ),
          const SizedBox(height: 32),
          Text('Video', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _pickVideo(ImageSource.camera),
                  icon: const Icon(Icons.videocam),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _pickVideo(ImageSource.gallery),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Icon(Icons.video_library), SizedBox(width: 8), Text('Gallery')],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_video != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.movie, size: 40),
                title: Text(_video!.name),
                subtitle: const Text('Video selected'),
              ),
            )
          else
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Text('No video selected')),
            ),
        ],
      ),
    );
  }
}
