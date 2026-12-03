# Shared game audio / 共享游戏音频

These seven tracks were supplied by a group member. JIN Minyi confirmed that they were made by a teammate; the individual author and production tools were not specified. The [original RAR and filename map](../../../docs/design/sources/audio_1201/) are preserved. Runtime files are Ogg Vorbis conversions of those MP3s, not newly generated music.

七段音频由组员提供，JIN Minyi 确认由小组成员制作，具体作者和工具未指定。[原 RAR 与文件映射](../../../docs/design/sources/audio_1201/)已保留。运行文件由原 MP3 转为 Ogg Vorbis，没有新生成音乐。

| File | Trigger / 触发 |
| --- | --- |
| `kitchen_music.ogg` | Continuous background music across stations / 跨站连续背景音乐 |
| `ui_click.ogg` | Enabled button clicks / 可用按钮点击 |
| `order_arrival.ogg` | A new order joins the running shift / 营业中新订单到达 |
| `ingredient_add.ogg` | Successfully adding duck or a side / 成功添加鸭肉或配菜 |
| `sauce_spread.ogg` | Successfully adding sauce / 成功涂酱 |
| `oven_fire.ogg` | Loop while viewing roasting with an occupied oven / 烤炉台有烤鸭时循环 |
| `score_reveal.ogg` | Final result revealed once / 最终评分揭示一次 |
| `score_reveal.ogg` (pitched down) | Expired ticket modal — no dedicated "guest is cross" track exists, so the same sting plays at `pitch_scale 0.72` and −4 dB. Replace the `angry` row in `shift_audio.gd` when the team records one. / 订单超时弹窗。组内没有“生气”音效，暂用同一段打分音降调 0.72、音量 −4 dB；组内录好后替换 `shift_audio.gd` 的 `angry` 一行即可。 |

The audio controller lives outside the rebuilt station views. Rendering, changing stations or reopening a ticket does not restart music or replay ingredient cues. Pause suspends sound, and **M** toggles mute even while an overlay is open. Restarting the shift keeps the current mute choice. Audio does not change scoring, gesture mappings or cooking rules.

音频控制器独立于反复刷新的界面，重绘、换站、重开小票不会重启音乐或重播加料。暂停会暂停声音，**M** 在弹层打开时也可切换静音，重开营业保留当前静音选择。音频不更改评分、手势映射或制作规则。

Headless checks decode streams and verify cue routing without opening an audio output. The graphical audio test also checks actual player states. Device playback checks do not establish perceived loudness or another person's feedback.

无窗口检查解码素材及验证事件，不开启音频输出；图形模式另外检查实际播放状态。设备播放检查不代表主观响度评价或其他人的反馈。
