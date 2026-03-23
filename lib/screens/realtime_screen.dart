import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/socket_service.dart';

class RealTimeScreen extends StatefulWidget {
  const RealTimeScreen({Key? key}) : super(key: key);

  @override
  State<RealTimeScreen> createState() => _RealTimeScreenState();
}

class _RealTimeScreenState extends State<RealTimeScreen> {
  int heartRate = 0;
  int spo2 = 0;
  double glucose = 0;
  DateTime? updated;

  @override
  void initState() {
    super.initState();
    _initSocket();
  }

  Future<void> _refreshData() async {
    // Reconnect socket to refresh data
    await SocketService().disconnect();
    await Future.delayed(const Duration(milliseconds: 500));
    await _initSocket();
  }

  Future<void> _initSocket() async {
    try {
      print('RealTimeScreen: Initializing socket...');
      await SocketService().listenToEvent((data) {
        print('RealTimeScreen: Received callback with data: $data');
        print('RealTimeScreen: Data type: ${data.runtimeType}');
        
        try {
          Map<String, dynamic> payload;
          if (data is String) {
            print('RealTimeScreen: Parsing string data');
            final decoded = jsonDecode(data);
            if (decoded is Map) {
              payload = Map<String, dynamic>.from(decoded);
            } else {
              print('RealTimeScreen: Decoded data is not a Map: $decoded');
              return;
            }
          } else if (data is Map) {
            print('RealTimeScreen: Converting map data');
            payload = Map<String, dynamic>.from(data);
          } else if (data is List && data.isNotEmpty) {
            // Handle case where data might be wrapped in an array
            print('RealTimeScreen: Data is a list, taking first element');
            final first = data[0];
            if (first is Map) {
              payload = Map<String, dynamic>.from(first);
            } else {
              print('RealTimeScreen: First element is not a Map: $first');
              return;
            }
          } else {
            print('RealTimeScreen: Unknown data type: ${data.runtimeType}, data: $data');
            return;
          }

          print('RealTimeScreen: Parsed payload: $payload');
          print('RealTimeScreen: Payload keys: ${payload.keys.toList()}');

          // Handle the data format: {"heart": 75, "spo2": 98, "glucose": 105.07554789519419}
          if (mounted) {
            setState(() {
              // Parse heart rate
              final heart = payload['heart'];
              if (heart != null) {
                if (heart is int) {
                  heartRate = heart;
                } else if (heart is num) {
                  heartRate = heart.toInt();
                }
                print('RealTimeScreen: Updated heartRate to $heartRate');
              }

              // Parse spo2
              final sp = payload['spo2'];
              if (sp != null) {
                if (sp is int) {
                  spo2 = sp;
                } else if (sp is num) {
                  spo2 = sp.toInt();
                }
                print('RealTimeScreen: Updated spo2 to $spo2');
              }

              // Parse glucose
              final g = payload['glucose'];
              if (g != null && g is num) {
                glucose = g.toDouble();
                print('RealTimeScreen: Updated glucose to $glucose');
              }

              // Update timestamp
              final time = payload['time'];
              if (time is String) {
                updated = DateTime.tryParse(time) ?? DateTime.now();
              } else {
                updated = DateTime.now();
              }
              print('RealTimeScreen: Updated timestamp to $updated');
            });
          } else {
            print('RealTimeScreen: Widget not mounted, skipping setState');
          }
        } catch (e, stackTrace) {
          // Log error for debugging
          print('RealTimeScreen: Error parsing socket data: $e');
          print('RealTimeScreen: Stack trace: $stackTrace');
          print('RealTimeScreen: Received data: $data');
        }
      });
      print('RealTimeScreen: Socket listener set up');
    } catch (e, stackTrace) {
      print('RealTimeScreen: Error initializing socket: $e');
      print('RealTimeScreen: Stack trace: $stackTrace');
    }
  }

  @override
  void dispose() {
    SocketService().disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Real Time Data', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                updated == null
                    ? 'Waiting for live data...'
                    : 'Last updated: ${_formatTime(updated!)}',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshData,
              color: Colors.redAccent,
              child: ListView(
                children: [
                  _StatCard(
                    title: 'Heart Rate',
                    value: '$heartRate',
                    unit: 'bpm',
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF7A7A), Color(0xFFFFB199)],
                    ),
                    icon: Icons.favorite,
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    title: 'Oxygen Level',
                    value: '$spo2',
                    unit: '%',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7AE7FF), Color(0xFF7AD6FF)],
                    ),
                    icon: Icons.air,
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    title: 'Glucose Level',
                    value: glucose.toStringAsFixed(1),
                    unit: 'mmol/L',
                    gradient: const LinearGradient(
                      colors: [Color(0xFFB78CFF), Color(0xFFA6C1FF)],
                    ),
                    icon: Icons.bloodtype,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final LinearGradient gradient;
  final IconData icon;

  const _StatCard({
    Key? key,
    required this.title,
    required this.value,
    required this.unit,
    required this.gradient,
    required this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        unit,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // small sparkline placeholder
          Container(
            width: 70,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(Icons.show_chart, color: Colors.white54),
            ),
          ),
        ],
      ),
    );
  }
}
