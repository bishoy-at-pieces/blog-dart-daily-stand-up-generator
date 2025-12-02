import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_initicon/flutter_initicon.dart';
import 'package:daily_recap_app/services/pieces_os_service.dart';
import 'package:daily_recap_app/services/daily_recap_service.dart';
import 'package:daily_recap_app/models/daily_recap_models.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Recap Dashboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Daily Recap Dashboard'),
    );
  }
}

String dateFormatter(DateTime date) {
  final now = DateTime.now();
  final difference = now.difference(date);

  if (difference.inDays == 0) {
    return 'Today';
  } else if (difference.inDays == 1) {
    return 'Yesterday';
  } else {
    return timeago.format(date);
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

enum LoadingState {
  loading,
  healthy,
  piecesOsNotRunning,
  geminiApiKeyMissing,
  somethingWentWrong,
}

class _MyHomePageState extends State<MyHomePage> {
  final PiecesOSService _piecesService = PiecesOSService();
  DailyRecapService? _recapService;

  List<DateTime> _loadedDays = [];
  final Map<DateTime, DailyRecapData> _recapsCache = {};
  final Map<DateTime, String> _errorCache = {}; // Track errors per day
  final Set<DateTime> _regenerating = {}; // Track which days are regenerating

  LoadingState _loadingState = LoadingState.loading;
  bool _isLoadingMore = false;
  int _visibleCards = 3;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    setState(() => _loadingState = LoadingState.loading);

    try {
      try {
        // Initialize Pieces OS Service
        await _piecesService.initialize();
      } catch (e) {
        setState(() {
          _loadingState = LoadingState.piecesOsNotRunning;
        });
      }

      await _piecesService.waitForInitialSync();

      // Get Gemini API key from environment (in production, use a config file)
      const apiKey = String.fromEnvironment('GEMINI_API_KEY');
      if (apiKey == '') {
        setState(() {
          _loadingState = LoadingState.geminiApiKeyMissing;
        });
        return;
      }

      if (apiKey.isNotEmpty) {
        _recapService = DailyRecapService(apiKey: apiKey);
        await _recapService!.initialize(); // Initialize Hive cache
      }

      // Get days with summaries
      _loadedDays = _piecesService.getDaysWithSummaries();

      // Load first 3 days
      await _loadRecapsForVisibleDays();

      setState(() => _loadingState = LoadingState.healthy);
    } catch (e) {
      // ignore: avoid_print
      print('Error initializing: $e');
      setState(() => _loadingState = LoadingState.somethingWentWrong);
    }
  }

  Future<void> _loadRecapsForVisibleDays() async {
    if (_recapService == null) return;

    final daysToLoad = _loadedDays.take(_visibleCards).toList();

    for (final day in daysToLoad) {
      if (!_recapsCache.containsKey(day) && !_errorCache.containsKey(day)) {
        try {
          final summariesWithContent = await _piecesService
              .getSummariesWithContentForDay(day);

          if (summariesWithContent.isNotEmpty) {
            final recap = await _recapService!.generateDailyRecap(
              date: day,
              summaries: summariesWithContent,
            );
            setState(() {
              _recapsCache[day] = recap;
              _errorCache.remove(day); // Clear any previous errors
            });
          }
        } catch (e) {
          // ignore: avoid_print
          print('Error loading recap for $day: $e');
          setState(() {
            _errorCache[day] = e.toString();
          });
        }
      }
    }
  }

  Future<void> _regenerateRecap(DateTime day) async {
    if (_recapService == null) return;

    setState(() {
      _regenerating.add(day);
      _errorCache.remove(day); // Clear error
    });

    try {
      final summariesWithContent = await _piecesService
          .getSummariesWithContentForDay(day);

      if (summariesWithContent.isNotEmpty) {
        final recap = await _recapService!.generateDailyRecap(
          date: day,
          summaries: summariesWithContent,
          forceRegenerate: true, // Bypass cache
        );

        setState(() {
          _recapsCache[day] = recap;
          _regenerating.remove(day);
        });
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error regenerating recap for $day: $e');
      setState(() {
        _errorCache[day] = e.toString();
        _regenerating.remove(day);
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);

    setState(() => _visibleCards += 3);

    await _loadRecapsForVisibleDays();

    setState(() => _isLoadingMore = false);
  }

  @override
  void dispose() {
    _piecesService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loadingState == LoadingState.loading
          ? _buildLoadingScreen()
          : _loadingState == LoadingState.healthy
          ? _buildRecapsList()
          : _buildErrorScreen(),
    );
  }

  Widget _buildLoadingScreen() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text('Connecting to Pieces OS...'),
          SizedBox(height: 10),
          Text('This may take a few seconds'),
        ],
      ),
    );
  }

  Widget _buildErrorScreen() {
    String message;
    IconData icon;
    switch (_loadingState) {
      case LoadingState.piecesOsNotRunning:
        message =
            'Pieces OS is not running. Please start Pieces OS and try again.';
        icon = Icons.cloud_off;
        break;
      case LoadingState.geminiApiKeyMissing:
        message =
            'Gemini API key is missing. Please set the API key and restart the app.';
        icon = Icons.vpn_key_off;
        break;
      case LoadingState.somethingWentWrong:
      default:
        message = 'Something went wrong. Please try again later.';
        icon = Icons.error_outline;
        break;
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.red),
          const SizedBox(height: 20),
          Text(
            message,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecapsList() {
    if (_loadedDays.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 20),
            Text(
              'No summaries found',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text('Start coding and Pieces will track your work!'),
          ],
        ),
      );
    }

    final visibleDays = _loadedDays.take(_visibleCards).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Cards flow horizontally, wrap to next row when overflow
          Center(
            child: Wrap(
              spacing: 16, // Horizontal spacing between cards
              runSpacing: 16, // Vertical spacing between rows
              alignment: WrapAlignment.center,
              children: visibleDays.map((day) {
                final recap = _recapsCache[day];
                final error = _errorCache[day];
                final isRegenerating = _regenerating.contains(day);

                return SizedBox(
                  width: 400, // Fixed width for each card
                  child: isRegenerating
                      ? _buildLoadingCard(day, isRegenerating: true)
                      : error != null
                      ? _buildErrorCard(day, error)
                      : recap != null
                      ? DailyRecapCard(
                          recap: recap,
                          onRegenerate: () => _regenerateRecap(day),
                        )
                      : _buildLoadingCard(day),
                );
              }).toList(),
            ),
          ),

          // Load More button centered
          if (visibleDays.length < _loadedDays.length)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: _isLoadingMore
                    ? const CircularProgressIndicator()
                    : ElevatedButton.icon(
                        onPressed: _loadMore,
                        icon: const Icon(Icons.expand_more),
                        label: const Text('Load More Days'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard(DateTime date, {bool isRegenerating = false}) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateFormatter(date),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      isRegenerating
                          ? 'Regenerating recap...'
                          : 'Generating recap with AI...',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(DateTime date, String error) {
    return Card(
      elevation: 4,
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red.shade700),
                const SizedBox(width: 8),
                Text(
                  dateFormatter(date),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            Text(
              DateFormat('MMMM d, y').format(date),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange.shade700),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Failed to generate recap',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'There was an issue generating the AI recap for this day.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () => _regenerateRecap(date),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DailyRecapCard extends StatelessWidget {
  final DailyRecapData recap;
  final VoidCallback onRegenerate;

  const DailyRecapCard({
    super.key,
    required this.recap,
    required this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Header with Regenerate button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateFormatter(recap.date),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      DateFormat('MMMM d, y').format(recap.date),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Regenerate recap',
                  onPressed: onRegenerate,
                  color: Colors.blue.shade700,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Daily Summary
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.summarize, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        recap.summary,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // People Worked With
            if (recap.people.isNotEmpty) ...[
              Text(
                "Worked With",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _buildPeopleWidgets(recap.people),
              ),
              const SizedBox(height: 16),
            ],

            // Projects
            if (recap.projects.isNotEmpty) ...[
              Text("Projects", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ..._buildProjectWidgets(recap.projects),
              const SizedBox(height: 16),
            ],

            // Reminders
            if (recap.reminders.isNotEmpty) ...[
              Text("Reminders", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ..._buildRemindersWidgets(recap.reminders),
              const SizedBox(height: 16),
            ],

            // Notes
            if (recap.notes.isNotEmpty) ...[
              Text("Notes", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ..._buildNotesWidgets(recap.notes),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPeopleWidgets(List<String> people) {
    return people.map((person) {
      return Tooltip(
        message: person,
        child: Initicon(
          text: person,
          size: 40,
          backgroundColor:
              Colors.primaries[person.hashCode % Colors.primaries.length],
        ),
      );
    }).toList();
  }

  List<Widget> _buildProjectWidgets(List<ProjectData> projects) {
    return projects.map((project) {
      Color statusColor;
      String statusText;
      IconData statusIcon;

      switch (project.status) {
        case ProjectStatus.completed:
          statusColor = Colors.green;
          statusText = "Completed";
          statusIcon = Icons.check_circle;
          break;
        case ProjectStatus.inProgress:
          statusColor = Colors.orange;
          statusText = "In Progress";
          statusIcon = Icons.sync;
          break;
        case ProjectStatus.notStarted:
          statusColor = Colors.grey;
          statusText = "Not Started";
          statusIcon = Icons.radio_button_unchecked;
          break;
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(statusIcon, color: statusColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          project.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: statusColor, width: 1),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    project.description,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildRemindersWidgets(List<String> reminders) {
    return reminders.map((reminder) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.alarm, color: Colors.amber.shade700, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(reminder)),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildNotesWidgets(List<String> notes) {
    return notes.map((note) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lightbulb_outline,
              color: Colors.purple.shade700,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(note)),
          ],
        ),
      );
    }).toList();
  }
}
