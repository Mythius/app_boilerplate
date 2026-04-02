import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class BasicInputsScreen extends StatefulWidget {
  const BasicInputsScreen({super.key});

  @override
  State<BasicInputsScreen> createState() => _BasicInputsScreenState();
}

class _BasicInputsScreenState extends State<BasicInputsScreen> {
  final _textController = TextEditingController();
  final _passwordController = TextEditingController();
  final _multilineController = TextEditingController();
  final _numberController = TextEditingController();

  bool _checkbox = false;
  bool _switch1 = false;
  bool _switch2 = true;
  String _radioValue = 'option1';
  double _slider = 0.4;
  RangeValues _rangeSlider = const RangeValues(0.2, 0.7);
  String? _dropdown;
  Set<String> _segmented = {'day'};
  bool _obscurePassword = true;

  Future<void> _post(String key, dynamic value) async {
    final ok = await ApiService.postJson({key: value});
    if (mounted) ApiService.showResult(context, ok, key);
  }

  @override
  void dispose() {
    _textController.dispose();
    _passwordController.dispose();
    _multilineController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Basic Inputs')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Text Fields'),
          TextField(
            controller: _textController,
            decoration: const InputDecoration(
              labelText: 'Standard text field',
              hintText: 'Enter some text',
              prefixIcon: Icon(Icons.edit),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => _post('text', v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            onSubmitted: (v) => _post('password', v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _multilineController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Multiline',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            onEditingComplete: () => _post('multiline', _multilineController.text),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _numberController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Numbers only',
              prefixIcon: Icon(Icons.tag),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => _post('number', int.tryParse(v) ?? v),
          ),
          const SizedBox(height: 24),

          _section('Checkbox & Switch'),
          CheckboxListTile(
            title: const Text('Checkbox option'),
            subtitle: const Text('Tap to toggle'),
            value: _checkbox,
            onChanged: (v) {
              setState(() => _checkbox = v!);
              _post('checkbox', v);
            },
          ),
          SwitchListTile(
            title: const Text('Notifications'),
            subtitle: const Text('Receive push notifications'),
            value: _switch1,
            onChanged: (v) {
              setState(() => _switch1 = v);
              _post('notifications', v);
            },
          ),
          SwitchListTile(
            title: const Text('Dark mode'),
            value: _switch2,
            onChanged: (v) {
              setState(() => _switch2 = v);
              _post('dark_mode', v);
            },
          ),
          const SizedBox(height: 24),

          _section('Radio Buttons'),
          RadioGroup<String>(
            groupValue: _radioValue,
            onChanged: (v) {
              setState(() => _radioValue = v!);
              _post('radio', v);
            },
            child: Column(
              children: [
                RadioListTile<String>(title: const Text('Option A'), value: 'option1'),
                RadioListTile<String>(title: const Text('Option B'), value: 'option2'),
                RadioListTile<String>(title: const Text('Option C'), value: 'option3'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _section('Sliders'),
          Text('Single slider: ${(_slider * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall),
          Slider(
            value: _slider,
            onChanged: (v) => setState(() => _slider = v),
            onChangeEnd: (v) => _post('slider', (v * 100).round()),
          ),
          const SizedBox(height: 8),
          Text(
              'Range slider: ${(_rangeSlider.start * 100).round()}% – ${(_rangeSlider.end * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall),
          RangeSlider(
            values: _rangeSlider,
            onChanged: (v) => setState(() => _rangeSlider = v),
            onChangeEnd: (v) => _post('range_slider', {
              'start': (v.start * 100).round(),
              'end': (v.end * 100).round(),
            }),
          ),
          const SizedBox(height: 24),

          _section('Dropdown'),
          DropdownButtonFormField<String>(
            initialValue: _dropdown,
            decoration: const InputDecoration(
              labelText: 'Pick a fruit',
              border: OutlineInputBorder(),
            ),
            items: ['Apple', 'Banana', 'Cherry', 'Durian', 'Elderberry']
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) {
              setState(() => _dropdown = v);
              if (v != null) _post('dropdown', v);
            },
          ),
          const SizedBox(height: 24),

          _section('Segmented Button'),
          Center(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'day', label: Text('Day'), icon: Icon(Icons.wb_sunny)),
                ButtonSegment(value: 'week', label: Text('Week'), icon: Icon(Icons.view_week)),
                ButtonSegment(value: 'month', label: Text('Month'), icon: Icon(Icons.calendar_month)),
              ],
              selected: _segmented,
              onSelectionChanged: (v) {
                setState(() => _segmented = v);
                _post('segmented', v.first);
              },
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      );
}
