import 'package:material_ui/material_ui.dart';

import 'campaign_ui.dart';
import 'game_audio.dart';

class GameAudioSettings extends StatelessWidget {
  const GameAudioSettings(this.audio, {super.key});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AudioSettings>(
    valueListenable: audio.settings,
    builder: (context, settings, _) {
      Widget volume(String label, double value, ValueChanged<double> change) =>
          Row(
            children: [
              SizedBox(
                width: 94,
                child: Text(
                  '$label ${(value * 100).round()}%',
                  style: const TextStyle(
                    color: campaignCream,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Expanded(
                child: Slider(
                  value: value,
                  divisions: 100,
                  activeColor: campaignGold,
                  inactiveColor: campaignAmber,
                  onChanged: change,
                  semanticFormatterCallback: (value) =>
                      '$label ${(value * 100).round()} %',
                ),
              ),
            ],
          );

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          volume('Música', settings.music, (value) {
            audio.changeSettings((
              music: value,
              effects: settings.effects,
              muted: settings.muted,
            ));
          }),
          volume('Efectos', settings.effects, (value) {
            audio.changeSettings((
              music: settings.music,
              effects: value,
              muted: settings.muted,
            ));
          }),
          CampaignButton(
            settings.muted ? 'ACTIVAR SONIDO' : 'SILENCIAR TODO',
            () => audio.changeSettings((
              music: settings.music,
              effects: settings.effects,
              muted: !settings.muted,
            )),
            compact: true,
          ),
        ],
      );
    },
  );
}
