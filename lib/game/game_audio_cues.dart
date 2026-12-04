enum GameTrack {
  menu('menu'),
  story('story'),
  levelOne('level_01'),
  levelTwo('level_02'),
  levelThree('level_03'),
  bossOne('boss_01'),
  bossTwo('boss_02'),
  bossThree('boss_03'),
  bossClear('boss_defeat', loop: false),
  victory('victory', loop: false),
  gameOver('game_over', loop: false);

  const GameTrack(this.file, {this.loop = true});

  final String file;
  final bool loop;

  static GameTrack level(int chapter) =>
      [levelOne, levelTwo, levelThree][chapter - 1];
  static GameTrack boss(int chapter) =>
      [bossOne, bossTwo, bossThree][chapter - 1];
}

enum GameSound {
  jump('jump'),
  land('land', gain: .46),
  step('step', gain: .26, cooldownMs: 115),
  crouch('crouch', gain: .55),
  sauce('collect_sauce'),
  heart('collect_heart'),
  block('block_hit'),
  damage('player_damage'),
  projectile('projectile', gain: .48, cooldownMs: 145),
  enemyDefeat('enemy_defeat'),
  bossHit('boss_hit'),
  bossDefeat('boss_defeat'),
  fragment('fragment'),
  switchOn('switch'),
  door('door'),
  rescue('rescue'),
  menuMove('menu_move', gain: .55, cooldownMs: 90),
  menuConfirm('menu_confirm', gain: .72),
  pause('pause'),
  complete('complete');

  const GameSound(this.file, {this.gain = 1, this.cooldownMs = 65});

  final String file;
  final double gain;
  final int cooldownMs;
}
