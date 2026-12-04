import 'package:material_ui/material_ui.dart';

import 'retro_game_hud.dart';
import 'game_audio.dart';
import 'game_audio_cues.dart';

const campaignInk = Color(0xff221722);
const campaignPanel = Color(0xff352333);
const campaignCream = Color(0xffffefd5);
const campaignGold = Color(0xffffca77);
const campaignAmber = Color(0xffad6948);

BoxDecoration campaignBorder({Color color = campaignPanel}) => BoxDecoration(
  color: color,
  border: Border.all(color: campaignAmber, width: 2),
  boxShadow: const [BoxShadow(color: campaignInk, offset: Offset(4, 4))],
);

class CampaignButton extends StatelessWidget {
  const CampaignButton(
    this.label,
    this.onPressed, {
    super.key,
    this.selected = false,
    this.onHover,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final ValueChanged<bool>? onHover;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final audio = GameAudioScope.of(context);
    return TextButton(
      onPressed: onPressed == null
          ? null
          : () {
              audio?.retryPlayback();
              audio?.effect(GameSound.menuConfirm, interface: true);
              onPressed!();
            },
      onHover: onHover,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, compact ? 23 : 37)),
        tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: compact ? 8 : 13),
        ),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return const Color(0xff77413c);
          }
          if (selected ||
              states.contains(WidgetState.focused) ||
              states.contains(WidgetState.hovered)) {
            return const Color(0xff5b3740);
          }
          return campaignInk;
        }),
        side: WidgetStatePropertyAll(
          BorderSide(color: selected ? campaignGold : campaignAmber),
        ),
      ),
      child: Semantics(
        label: label,
        child: RetroPixelText(
          selected ? '> $label' : label,
          color: onPressed == null
              ? const Color(0xffc1a5a0)
              : selected
              ? campaignGold
              : campaignCream,
          scale: 2,
        ),
      ),
    );
  }
}

class CampaignHeading extends StatelessWidget {
  const CampaignHeading(this.text, {super.key, this.scale = 3});
  final String text;
  final int scale;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: text,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(scale.toDouble(), scale.toDouble()),
            child: RetroPixelText(text, color: campaignInk, scale: scale),
          ),
          RetroPixelText(text, color: campaignGold, scale: scale),
        ],
      ),
    ),
  );
}

class CampaignControls extends StatelessWidget {
  const CampaignControls({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Text(
    '← → / A D  Moverse\nEspacio / ↑ / W  Saltar\n↓ / S  Agacharse\nP / Esc  Pausar',
    textAlign: TextAlign.center,
    style: TextStyle(
      color: campaignCream,
      fontSize: compact ? 11 : 15,
      height: compact ? 1.18 : 1.5,
      fontFamily: 'monospace',
    ),
  );
}
