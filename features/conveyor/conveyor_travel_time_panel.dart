import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';

import '../../models/conveyor_travel_time.dart';

/// Distance input and live travel-time estimate for the conveyor screen.
class ConveyorTravelTimePanel extends StatefulWidget {
  const ConveyorTravelTimePanel({
    super.key,
    required this.speedMmS,
    required this.usesAverage,
  });

  final double? speedMmS;
  final bool usesAverage;

  @override
  State<ConveyorTravelTimePanel> createState() =>
      _ConveyorTravelTimePanelState();
}

class _ConveyorTravelTimePanelState extends State<ConveyorTravelTimePanel> {
  String _distance = '';

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final distance = ConveyorTravelTime.parseDistance(_distance);
    final time = ConveyorTravelTime.milliseconds(distance, widget.speedMmS);
    final status = _distance.trim().isNotEmpty && distance == null
        ? 'Enter a distance greater than zero'
        : distance != null && time == null
        ? 'Waiting for a valid speed'
        : '';
    final timeLabel = time?.toStringAsFixed(1) ?? '—';
    final speed = widget.speedMmS;
    final speedLabel = speed?.toStringAsFixed(1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 190,
              child: TextField(
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  label: Text('Distance (mm)'),
                  hint: Text('100'),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _distance = value),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Estimated travel time: $timeLabel ms',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (speedLabel != null)
                  Text(
                    widget.usesAverage
                        ? 'Average speed: $speedLabel mm/s'
                        : 'Current speed: $speedLabel mm/s',
                  ),
                if (status.isNotEmpty) Text(status),
                if (_distance.trim().isEmpty)
                  const Text('Enter a distance in mm'),
                const SizedBox(height: 4),
                const Text('Uses the measured speed, assuming constant speed.'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
