import 'package:flutter/material.dart';

import 'gemini_service.dart';
import 'weather_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController cityController = TextEditingController();

  String? cityName;
  double? temperature;
  String? condition;
  String? humidity;
  String? windSpeed;
  String advice = '';

  bool isLoading = false;
  bool isAdviceLoading = false;

  @override
  void dispose() {
    cityController.dispose();
    super.dispose();
  }

  Future<void> fetchWeather() async {
    final query = cityController.text.trim();
    if (query.isEmpty) {
      _showMessage('Enter a city name first.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      isLoading = true;
      isAdviceLoading = false;
      advice = '';
    });

    try {
      final data = await WeatherService.getWeather(query);
      final current = data['current'] as Map<String, dynamic>;
      final location = data['location'] as Map<String, dynamic>;
      final city = location['name'] as String? ?? query;
      final temp = (current['temp_c'] as num?)?.toDouble() ?? 0;
      final weatherCondition =
          (current['condition'] as Map<String, dynamic>)['text'] as String? ??
              'Unknown';
      final hum = current['humidity'].toString();
      final wind = current['wind_kph'].toString();

      if (!mounted) {
        return;
      }

      setState(() {
        cityName = city;
        temperature = temp;
        condition = weatherCondition;
        humidity = '$hum %';
        windSpeed = '$wind kph';
        isLoading = false;
        isAdviceLoading = true;
      });

      final aiAdvice = await GeminiService.getWeatherAdvice(
        weatherCondition,
        temp,
        city,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        advice = aiAdvice;
        isAdviceLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        isAdviceLoading = false;
      });

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  IconData _resolveWeatherIcon(String? text) {
    final value = (text ?? '').toLowerCase();
    if (value.contains('sun') || value.contains('clear')) {
      return Icons.wb_sunny_outlined;
    }
    if (value.contains('rain') || value.contains('drizzle')) {
      return Icons.grain_rounded;
    }
    if (value.contains('storm') || value.contains('thunder')) {
      return Icons.flash_on_rounded;
    }
    if (value.contains('snow') || value.contains('ice')) {
      return Icons.ac_unit_rounded;
    }
    return Icons.cloud_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasWeather = cityName != null && condition != null && temperature != null;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFDCEBFF),
                    Color(0xFFEFF6FF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(34),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alpine Weather',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1D3557),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Minimal live weather with a quieter, spacious interface and short AI guidance.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF4A678B),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x120A1A33),
                    blurRadius: 24,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Search weather',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF243B58),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: cityController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => fetchWeather(),
                    decoration: InputDecoration(
                      hintText: 'Enter a city name',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isLoading ? null : fetchWeather,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2F5C8F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Get current weather'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (isLoading)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      minHeight: 8,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    SizedBox(height: 14),
                    Text('Loading the latest conditions...'),
                  ],
                ),
              ),
            if (!isLoading && !hasWeather)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFD),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0xFFDDE7F2)),
                ),
                child: const Text(
                  'This version strips the layout back to essentials: open spacing, soft surfaces, and a calmer hierarchy.',
                  style: TextStyle(
                    color: Color(0xFF54708E),
                    height: 1.5,
                  ),
                ),
              ),
            if (hasWeather) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120A1A33),
                      blurRadius: 24,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cityName!,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1E3552),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                condition!,
                                style: const TextStyle(
                                  color: Color(0xFF607D9C),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAF2FC),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _resolveWeatherIcon(condition),
                            size: 34,
                            color: const Color(0xFF2F5C8F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '${temperature!.round()}°C',
                      style: const TextStyle(
                        fontSize: 58,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF183252),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: Color(0xFFE2EBF4)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricLine(
                            label: 'Humidity',
                            value: humidity!,
                            icon: Icons.water_drop_outlined,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _MetricLine(
                            label: 'Wind',
                            value: windSpeed!,
                            icon: Icons.air_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFDDE7F2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 4,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFF7CA9E8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Alpine AI advice',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF243B58),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (isAdviceLoading)
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LinearProgressIndicator(
                                  minHeight: 8,
                                  borderRadius: BorderRadius.all(Radius.circular(999)),
                                ),
                                SizedBox(height: 12),
                                Text('Gemini is preparing a short clear note...'),
                              ],
                            )
                          else
                            Text(
                              advice,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: const Color(0xFF56708F),
                                height: 1.55,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FB),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF2F5C8F)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF5E7A98),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF1E3552),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
