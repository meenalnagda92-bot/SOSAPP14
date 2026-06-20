import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class SirenScreen extends StatefulWidget {
  const SirenScreen({super.key});

  @override
  State<SirenScreen> createState() => _SirenScreenState();
}

class _SirenScreenState extends State<SirenScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _isActive = false;
  bool _isLoading = false;

  late final AnimationController _controller;
  late final Animation<Color?> _colorAnimation;

  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _colorAnimation = ColorTween(
      begin: Colors.red,
      end: Colors.blue,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _setupAudio();
  }

  Future<void> _setupAudio() async {
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    await _audioPlayer.setVolume(1.0);
  }

  Future<void> _toggleSiren() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (!_isActive) {
        await _audioPlayer.stop();

        await _audioPlayer.play(
          AssetSource('audio/siren.mp3'),
          volume: 1.0,
        );

        _controller.repeat(reverse: true);

        if (!mounted) return;

        setState(() {
          _isActive = true;
        });
      } else {
        await _stopSiren();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Siren play nahi ho pa raha: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _stopSiren() async {
    await _audioPlayer.stop();

    _controller.stop();
    _controller.reset();

    if (!mounted) return;

    setState(() {
      _isActive = false;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (_isActive) {
        _stopSiren();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Emergency Siren",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: AnimatedBuilder(
          animation: _colorAnimation,
          builder: (context, child) {
            return Container(
              width: double.infinity,
              height: double.infinity,
              color: _isActive
                  ? (_colorAnimation.value ?? Colors.red).withOpacity(0.42)
                  : Colors.black,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        kToolbarHeight -
                        MediaQuery.of(context).padding.top,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 30),

                        AnimatedScale(
                          scale: _isActive ? 1.1 : 1.0,
                          duration: const Duration(milliseconds: 300),
                          child: Icon(
                            Icons.campaign_rounded,
                            size: 125,
                            color: _isActive
                                ? (_colorAnimation.value ?? Colors.red)
                                : Colors.grey.shade700,
                          ),
                        ),

                        const SizedBox(height: 30),

                        Text(
                          _isActive ? "SIREN ACTIVE" : "SIREN OFF",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _isActive ? Colors.white : Colors.grey,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          _isActive
                              ? "Emergency alert is running"
                              : "Tap START to activate emergency siren",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 55),

                        GestureDetector(
                          onTap: _toggleSiren,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 185,
                            height: 185,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isActive ? Colors.white : Colors.red,
                              border: Border.all(
                                color: _isActive
                                    ? Colors.red
                                    : Colors.white.withOpacity(0.25),
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isActive ? Colors.white : Colors.red)
                                      .withOpacity(0.55),
                                  blurRadius: 35,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                            child: Center(
                              child: _isLoading
                                  ? CircularProgressIndicator(
                                color: _isActive
                                    ? Colors.red
                                    : Colors.white,
                              )
                                  : Text(
                                _isActive ? "STOP" : "START",
                                style: TextStyle(
                                  color: _isActive
                                      ? Colors.red
                                      : Colors.white,
                                  fontSize: 31,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 45),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.12),
                            ),
                          ),
                          child: const Text(
                            "Press START to activate a loud emergency siren and flashing alert screen. Use this feature only during emergency situations.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              height: 1.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}