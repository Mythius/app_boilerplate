import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DateTimeScreen extends StatefulWidget {
  const DateTimeScreen({super.key});

  @override
  State<DateTimeScreen> createState() => _DateTimeScreenState();
}

class _DateTimeScreenState extends State<DateTimeScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  DateTimeRange? _selectedRange;

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (result == null || !mounted) return;
    setState(() => _selectedDate = result);
    final ok = await ApiService.postJson({'date': _fmt(result)});
    if (mounted) ApiService.showResult(context, ok, 'date');
  }

  Future<void> _pickTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (result == null || !mounted) return;
    setState(() => _selectedTime = result);
    final timeStr = '${result.hour.toString().padLeft(2, '0')}:${result.minute.toString().padLeft(2, '0')}';
    final ok = await ApiService.postJson({'time': timeStr});
    if (mounted) ApiService.showResult(context, ok, 'time');
  }

  Future<void> _pickDateRange() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _selectedRange,
    );
    if (result == null || !mounted) return;
    setState(() => _selectedRange = result);
    final ok = await ApiService.postJson({
      'date_range': {'start': _fmt(result.start), 'end': _fmt(result.end)},
    });
    if (mounted) ApiService.showResult(context, ok, 'date range');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Date & Time')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DemoCard(
            icon: Icons.calendar_today,
            title: 'Date Picker',
            value: _selectedDate != null ? _fmt(_selectedDate!) : 'Not selected',
            onTap: _pickDate,
          ),
          const SizedBox(height: 16),
          _DemoCard(
            icon: Icons.access_time,
            title: 'Time Picker',
            value: _selectedTime != null ? _selectedTime!.format(context) : 'Not selected',
            onTap: _pickTime,
          ),
          const SizedBox(height: 16),
          _DemoCard(
            icon: Icons.date_range,
            title: 'Date Range Picker',
            value: _selectedRange != null
                ? '${_fmt(_selectedRange!.start)}  →  ${_fmt(_selectedRange!.end)}'
                : 'Not selected',
            onTap: _pickDateRange,
          ),
          const SizedBox(height: 32),
          if (_selectedDate != null || _selectedTime != null || _selectedRange != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected values', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    if (_selectedDate != null) Text('Date: ${_fmt(_selectedDate!)}'),
                    if (_selectedTime != null) Text('Time: ${_selectedTime!.format(context)}'),
                    if (_selectedRange != null)
                      Text('Range: ${_fmt(_selectedRange!.start)} → ${_fmt(_selectedRange!.end)}'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DemoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _DemoCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(value),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
