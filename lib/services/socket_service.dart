import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketService {
  static final SocketService _instance = SocketService._internal();

  factory SocketService() {
    return _instance;
  }

  SocketService._internal();

  io.Socket? _socket;

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_base_url') ?? '';
  }

  Future<String> _getEventName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('socket_event_name') ?? 'heart_data';
  }

  Future<io.Socket?> connect() async {
    final baseUrl = await _getBaseUrl();
    if (baseUrl.isEmpty) {
      print('Socket: Base URL is empty');
      return null;
    }

    // Ensure we only create one active socket
    if (_socket != null && _socket!.connected) {
      print('Socket: Reusing existing connected socket');
      return _socket;
    }

    // Disconnect existing socket if not connected
    if (_socket != null) {
      print('Socket: Disposing old socket');
      _socket!.dispose();
      _socket = null;
    }

    final uri = baseUrl; // Expecting full socket URL from settings
    print('Socket: Connecting to $uri');

    final socket = io.io(
      uri,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(1000)
          .setTimeout(5000)
          .build(),
    );

    _socket = socket;
    
    // Manually connect if not auto-connecting
    if (!socket.connected) {
      print('Socket: Manually connecting...');
      socket.connect();
    }
    
    return _socket;
  }

  Future<void> disconnect() async {
    _socket?.dispose();
    _socket = null;
  }

  Future<void> listenToEvent(void Function(dynamic data) onData) async {
    final socket = await connect();
    if (socket == null) {
      print('Socket: Failed to create socket');
      return;
    }

    final eventName = await _getEventName();
    print('Socket: Listening for event "$eventName"');

    // Set up connection handler first - BEFORE setting up event listeners
    socket.onConnect((_) {
      print('Socket: ✅ Connected successfully!');
      print('Socket: Connection ID: ${socket.id}');
    });
    
    socket.onDisconnect((reason) {
      print('Socket: ❌ Disconnected - Reason: $reason');
    });
    
    socket.onError((error) {
      print('Socket: ⚠️ Error occurred - $error');
    });
    
    socket.onConnectError((error) {
      print('Socket: ⚠️ Connection error - $error');
    });

    // Remove any existing listeners for this event to avoid duplicates
    socket.off(eventName);
    socket.off('message');
    
    // Set up the event listener for the configured event
    socket.on(eventName, (data) {
      print('Socket: 📨 Received data on event "$eventName": $data');
      print('Socket: Data type: ${data.runtimeType}');
      onData(data);
    });
    
    // Also listen to 'message' event as fallback
    socket.on('message', (data) {
      print('Socket: 📨 Received data on "message" event: $data');
      onData(data);
    });
    
    // Listen to all events for debugging
    socket.onAny((event, data) {
      if (event != 'heartbeat' && event != 'ping' && event != 'pong') {
        print('Socket: 📡 Received event "$event" with data: $data');
      }
    });
    
    // Check connection status
    if (socket.connected) {
      print('Socket: ✅ Already connected (ID: ${socket.id})');
    } else {
      print('Socket: ⏳ Waiting for connection...');
      print('Socket: Connection state: ${socket.connected}');
      
      // Wait a bit and check again
      Future.delayed(const Duration(seconds: 2), () {
        if (socket.connected) {
          print('Socket: ✅ Connected after delay (ID: ${socket.id})');
        } else {
          print('Socket: ⚠️ Still not connected after 2 seconds');
          print('Socket: Attempting manual reconnect...');
          socket.connect();
        }
      });
    }
  }
}
