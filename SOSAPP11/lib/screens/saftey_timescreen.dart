import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sos_app/screens/emergency_screen.dart';

class SafetyTimerScreen extends StatefulWidget {
  const SafetyTimerScreen({super.key});

  @override
  State<SafetyTimerScreen> createState() => _SafetyTimerScreenState();
}

class _SafetyTimerScreenState extends State<SafetyTimerScreen> {
  int _selectedMinutes = 30;
  int _remainingSeconds = 0;
  bool _isRunning = false;
  Timer? _timer;

  void _startTimer() {
    _timer?.cancel();

    setState(() {
      _isRunning = true;
      _remainingSeconds = _selectedMinutes * 60;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        timer.cancel();
        _triggerSOS();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();

    setState(() {
      _isRunning = false;
      _remainingSeconds = 0;
    });
  }

  void _triggerSOS() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const EmergencyScreen(),
      ),
    );
  }

  String _formatTime(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;

    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.timer_outlined,
            color: Colors.purple,
            size: 40,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              "If you don't check in before the timer expires, an SOS will be automatically triggered.",
              style: TextStyle(
                color: Colors.purple.shade700,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay() {
    double size = MediaQuery.of(context).size.width * 0.45;

    if (size > 250) size = 250;
    if (size < 180) size = 180;

    double progress = 1.0;

    if (_isRunning && _selectedMinutes > 0) {
      progress = _remainingSeconds / (_selectedMinutes * 60);
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 12,
            color: Colors.purple,
            backgroundColor: Colors.grey.shade300,
            strokeCap: StrokeCap.round,
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isRunning
                  ? _formatTime(_remainingSeconds)
                  : '${_selectedMinutes.toString().padLeft(2, '0')}:00',
              style: TextStyle(
                fontSize: size * 0.20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _isRunning ? "REMAINING" : "MINUTES",
              style: const TextStyle(
                letterSpacing: 3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Safety Timer"),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildInfoCard(),

              const SizedBox(height: 30),

              _buildTimerDisplay(),

              const SizedBox(height: 30),

              if (!_isRunning) ...[
                Text(
                  "Adjust duration: $_selectedMinutes min",
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                Slider(
                  value: _selectedMinutes.toDouble(),
                  min: 1,
                  max: 120,
                  divisions: 119,
                  activeColor: Colors.purple,
                  label: "$_selectedMinutes min",
                  onChanged: (value) {
                    setState(() {
                      _selectedMinutes = value.toInt();
                    });
                  },
                ),
              ],

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed:
                  _isRunning ? _stopTimer : _startTimer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRunning
                        ? Colors.grey.shade300
                        : Colors.purple,
                    foregroundColor: _isRunning
                        ? Colors.black
                        : Colors.white,
                  ),
                  child: Text(
                    _isRunning
                        ? "STOP & CHECK-IN"
                        : "START SAFETY TIMER",
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}