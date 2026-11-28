import 'package:flutter/material.dart';
import 'package:nour/models/client.dart';

import 'client_details_weight_chart.dart';

class ClientDetailsCard extends StatelessWidget {
  const ClientDetailsCard({
    super.key,
    required this.client,
    required this.addedTimeLabel,
    required this.weightPoints,
    required this.onShowVisits,
  });

  final Client client;
  final String addedTimeLabel;
  final List<WeightChartPoint> weightPoints;
  final VoidCallback onShowVisits;

  static const _teal = Color(0xFF055F67);
  static const _sage = Color(0xFF67917D);
  static const _dark = Color(0xFF0A393C);

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(color: _sage, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: _dark,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withValues(alpha: 0.94),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: const Color(0xFF9EB998).withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              client.name,
              style: const TextStyle(
                color: _teal,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              addedTimeLabel,
              style: const TextStyle(color: _sage, fontSize: 13),
            ),
            const SizedBox(height: 28),
            _detail('Age', client.age),
            _detail('Phone number', client.number),
            _detail('Height', client.height),
            _detail('Weight', client.weight),
            const SizedBox(height: 24),
            const Text(
              'Weight progress',
              style: TextStyle(
                color: _teal,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            ClientDetailsWeightChart(points: weightPoints),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onShowVisits,
                icon: const Icon(Icons.event_note_rounded),
                label: const Text('Show Visits'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
