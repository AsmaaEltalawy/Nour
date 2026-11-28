import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:nour/viewmodels/body_measurement_view_model.dart';
import 'package:nour/viewmodels/client_visits_view_model.dart';
import 'package:nour/models/client.dart';

import '../widgets/body_measurement_widget.dart';
import 'client_details_card.dart';
import 'client_details_weight_chart.dart';
import 'client_visits_screen.dart';

class ClientDetailsScreen extends StatefulWidget {
  const ClientDetailsScreen({
    super.key,
    required this.client,
    required this.addedTimeLabel,
  });

  final Client client;
  final String addedTimeLabel;

  @override
  State<ClientDetailsScreen> createState() => _ClientDetailsScreenState();
}

class _ClientDetailsScreenState extends State<ClientDetailsScreen> {
  late final ClientVisitsViewModel _visitsViewModel;

  @override
  void initState() {
    super.initState();

    final identity = [
      widget.client.name,
      widget.client.age,
      widget.client.number,
    ].join('|');

    final storageKey = widget.client.id != null
        ? 'client_visits_${widget.client.id}'
        : 'client_visits_${base64Url.encode(utf8.encode(identity))}';

    _visitsViewModel = ClientVisitsViewModel(
      storageKey: storageKey,
      clientId: widget.client.id,
    )..addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _visitsViewModel.removeListener(_refresh);
    _visitsViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weightPoints = <WeightChartPoint>[];

    for (final visit in _visitsViewModel.visits) {
      final weight = double.tryParse(
        visit.sectionData['sizes']?['Weight (kg)']?.trim() ?? '',
      );

      if (weight != null && weight > 0) {
        weightPoints.add(WeightChartPoint(visit.date, weight));
      }
    }

    if (weightPoints.isEmpty) {
      final weight = double.tryParse(widget.client.weight);

      if (weight != null && weight > 0) {
        weightPoints.add(WeightChartPoint(DateTime.now(), weight));
      }
    }

    weightPoints.sort((a, b) => a.date.compareTo(b.date));

    final bodyViewModel = BodyMeasurementViewModel.fromVisits(
      client: widget.client,
      visits: _visitsViewModel.visits,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFCFCF9),
      appBar: AppBar(
        title: const Text('Client Details'),
        backgroundColor: const Color(0xFFFCFCF9),
        foregroundColor: const Color(0xFF0A393C),
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, right: 6),
              child: SizedBox(
                width: 170,
                child: Image.asset(
                  'lib/assets/images/flower.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.topRight,
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 820;

                    final detailsCard = ClientDetailsCard(
                      client: widget.client,
                      addedTimeLabel: widget.addedTimeLabel,
                      weightPoints: weightPoints,
                      onShowVisits: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ClientVisitsScreen(client: widget.client),
                          ),
                        );
                      },
                    );

                    final bodyWidget = BodyMeasurementWidget(
                      viewModel: bodyViewModel,
                    );

                    if (isWide) {
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 2000),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: detailsCard),
                            const SizedBox(width: 28),
                            Expanded(flex: 5, child: bodyWidget),
                          ],
                        ),
                      );
                    }

                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        children: [
                          detailsCard,
                          const SizedBox(height: 20),
                          bodyWidget,
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
