import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:pieces_os_client/api.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:daily_recap_app/models/daily_recap_models.dart';

/// Service to interact with Pieces OS for LTM (Long Term Memory) tracking
class PiecesOSService {
  // Pieces OS configuration
  static const String baseUrl = 'http://localhost:39300';
  static const String websocketUrl = 'ws://localhost:39300';

  // API clients
  late final ApiClient client;
  late final ConnectorApi _connectorApi;
  late final WorkstreamSummaryApi _workstreamSummaryApi;
  late final AnnotationApi _annotationApi;

  // Application context
  Context? _context;

  // WebSocket channel and stream
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;

  // Cache for workstream summaries grouped by day
  final Map<DateTime, List<WorkstreamSummary>> _summariesByDay = {};

  // Stream controller to notify listeners of cache updates
  final StreamController<Map<DateTime, List<WorkstreamSummary>>>
  _summariesStreamController =
      StreamController<Map<DateTime, List<WorkstreamSummary>>>.broadcast();

  // Track initial WebSocket sync
  Completer<void>? _initialSyncCompleter;

  // Application info
  final ApplicationNameEnum appName = ApplicationNameEnum.OPEN_SOURCE;
  final String appVersion = "0.0.1";
  final PlatformEnum platform = Platform.operatingSystem == "windows"
      ? PlatformEnum.WINDOWS
      : Platform.operatingSystem == "macos"
      ? PlatformEnum.MACOS
      : PlatformEnum.LINUX;

  // Track if service is initialized
  bool _isInitialized = false;

  PiecesOSService() {
    client = ApiClient(basePath: baseUrl);
    _connectorApi = ConnectorApi(client);
    _workstreamSummaryApi = WorkstreamSummaryApi(client);
    _annotationApi = AnnotationApi(client);
  }

  bool get _isInitialSyncComplete =>
      _initialSyncCompleter?.isCompleted ?? false;

  /// Stream of workstream summaries grouped by day
  /// Listen to this to get updates when new summaries arrive
  Stream<Map<DateTime, List<WorkstreamSummary>>> get summariesStream =>
      _summariesStreamController.stream;

  /// Get the current cached summaries grouped by day
  Map<DateTime, List<WorkstreamSummary>> get cachedSummaries =>
      Map.unmodifiable(_summariesByDay);

  /// Register/Connect the application to Pieces OS
  Future<Application> connectApplication() async {
    if (_context?.application != null) {
      return _context!.application;
    }

    try {
      final seededApp = SeededTrackedApplication(
        name: appName,
        platform: platform,
        version: appVersion,
      );

      final connection = SeededConnectorConnection(application: seededApp);

      _context = await _connectorApi.connect(
        seededConnectorConnection: connection,
      );

      if (_context?.application == null) {
        throw Exception(
          'Failed to connect to Pieces OS: No application returned',
        );
      }

      // ignore: avoid_print
      print(
        'Successfully connected to Pieces OS: ${_context!.application.name}',
      );
      return _context!.application;
    } catch (e) {
      // ignore: avoid_print
      print('Error connecting to Pieces OS: $e');
      rethrow;
    }
  }

  /// Initialize the service - connects to Pieces OS and starts WebSocket listener
  Future<void> initialize() async {
    if (_isInitialized) {
      // ignore: avoid_print
      print('Service already initialized');
      return;
    }

    try {
      // Connect to Pieces OS
      await connectApplication();

      // Start WebSocket listener (handles both initial load and real-time updates)
      _startWebSocketListener();

      _isInitialized = true;
      // ignore: avoid_print
      print('PiecesOSService initialized successfully');
    } catch (e) {
      // ignore: avoid_print
      print('Error initializing PiecesOSService: $e');
      rethrow;
    }
  }

  /// Wait for the initial WebSocket sync to complete
  /// Only blocks on the first call, returns immediately after
  Future<void> waitForInitialSync() async {
    // If already synced, return immediately
    if (_isInitialSyncComplete) {
      return;
    }

    // If sync is in progress, wait for it
    if (_initialSyncCompleter != null) {
      return _initialSyncCompleter!.future;
    }

    // Start waiting for first sync
    _initialSyncCompleter = Completer<void>();
    return _initialSyncCompleter!.future;
  }

  /// Start the WebSocket listener that runs continuously
  void _startWebSocketListener() {
    try {
      final wsUrl = '$websocketUrl/workstream_summaries/stream/identifiers';
      _wsChannel = WebSocketChannel.connect(Uri.parse(wsUrl));

      // ignore: avoid_print
      print('WebSocket connected to $wsUrl');

      // Listen to the WebSocket stream continuously
      _wsSubscription = _wsChannel!.stream.listen(
        (message) async {
          try {
            final streamedIdentifiers = StreamedIdentifiers.fromJson(
              jsonDecode(message),
            );
            for (final id in streamedIdentifiers!.iterable) {
              final summaryId = id.workstreamSummary?.id;
              if (summaryId != null) {
                // Fetch and cache the new summary
                await _fetchAndCacheSummary(summaryId);
              }
            }

            // Mark initial sync as complete after first message
            _initialSyncCompleter?.complete();
          } catch (e) {
            // ignore: avoid_print
            print('Error processing WebSocket message: $e');
          }
        },
        onDone: () {
          // ignore: avoid_print
          print('WebSocket connection closed');
          // Optionally reconnect
          _reconnectWebSocket();
        },
        onError: (error) {
          // ignore: avoid_print
          print('WebSocket error: $error');
          // Optionally reconnect
          _reconnectWebSocket();
        },
      );
    } catch (e) {
      // ignore: avoid_print
      print('Error starting WebSocket listener: $e');
    }
  }

  /// Reconnect to WebSocket after a delay
  void _reconnectWebSocket() {
    if (!_isInitialized) return;

    // ignore: avoid_print
    print('Attempting to reconnect WebSocket in 5 seconds...');

    Future.delayed(const Duration(seconds: 5), () {
      if (_isInitialized) {
        _startWebSocketListener();
      }
    });
  }

  /// Fetch a summary and add it to the cache
  Future<void> _fetchAndCacheSummary(String identifier) async {
    try {
      final summary = await _workstreamSummaryApi
          .workstreamSummariesSpecificWorkstreamSummarySnapshot(identifier);
      if (summary == null) {
        return;
      }

      // Get the day key for this summary
      final createdDate = summary.created.value;
      final dayKey = DateTime(
        createdDate.year,
        createdDate.month,
        createdDate.day,
      );

      // Add to cache
      _summariesByDay.putIfAbsent(dayKey, () => []);

      // Check if summary already exists (avoid duplicates)
      final existingIndex = _summariesByDay[dayKey]!.indexWhere(
        (s) => s.id == summary.id,
      );

      if (existingIndex != -1) {
        // Update existing summary
        _summariesByDay[dayKey]![existingIndex] = summary;
      } else {
        // Add new summary
        _summariesByDay[dayKey]!.add(summary);
      }

      // Notify listeners of the update
      _summariesStreamController.add(Map.unmodifiable(_summariesByDay));

      // ignore: avoid_print
      print('Added/Updated summary ${summary.id} for day $dayKey');
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching and caching summary $identifier: $e');
    }
  }

  /// Get summaries for a specific day from cache
  List<WorkstreamSummary> getSummariesForDay(DateTime date) {
    final dayKey = DateTime(date.year, date.month, date.day);
    return _summariesByDay[dayKey] ?? [];
  }

  /// Get all days that have summaries (sorted most recent first)
  List<DateTime> getDaysWithSummaries() {
    final days = _summariesByDay.keys.toList();
    days.sort((a, b) => b.compareTo(a)); // Most recent first
    return days;
  }

  /// Get the summary content from a workstream summary's annotations
  Future<String?> getSummaryContent(WorkstreamSummary summary) async {
    try {
      // Loop through annotations to find the DESCRIPTION type
      for (final annotationRef
          in summary.annotations?.indices.keys.toList() ?? []) {
        // Fetch the full annotation using AnnotationApi (singular)
        final annotation = await _annotationApi
            .annotationSpecificAnnotationSnapshot(annotationRef);
        if (annotation == null) {
          continue;
        }

        // Check if this is a DESCRIPTION type annotation
        if (annotation.type == AnnotationTypeEnum.DESCRIPTION) {
          // Return the text content
          return annotation.text;
        }
      }

      return null;
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching annotation content for ${summary.id}: $e');
      return null;
    }
  }

  /// Get summaries with their content for a specific day
  Future<List<SummaryWithContent>> getSummariesWithContentForDay(
    DateTime date,
  ) async {
    final summaries = getSummariesForDay(date);
    final List<SummaryWithContent> summariesWithContent = [];

    for (final summary in summaries) {
      final content = await getSummaryContent(summary);
      if (content != null && content.isNotEmpty) {
        summariesWithContent.add(
          SummaryWithContent(
            id: summary.id,
            title: summary.name,
            content: content,
            timestamp: summary.created.value,
          ),
        );
      }
    }

    return summariesWithContent;
  }

  /// Disconnect from Pieces OS and cleanup resources
  void dispose() {
    _isInitialized = false;

    // Close WebSocket
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();

    // Close stream controller
    _summariesStreamController.close();

    // Clear cache
    _summariesByDay.clear();

    // Clear context
    _context = null;

    // ignore: avoid_print
    print('PiecesOSService disposed');
  }
}
