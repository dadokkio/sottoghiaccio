import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../i18n.dart';
import '../online.dart';
import '../store.dart';
import 'game_screen.dart';
import 'style.dart';

enum _Phase { connecting, menu, searching, hosting, joining, failed }

/// Accesso, ricerca dell'avversaria e stanze con codice.
class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key});

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  _Phase _phase = _Phase.connecting;
  String _code = '';
  String _error = '';
  final _name = TextEditingController(text: Store.nickname);
  final _join = TextEditingController();
  int _attempt = 0;

  /// La partita è partita: da qui la stanza la gestisce la partita.
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    if (_phase == _Phase.searching) Online.cancelQueue();
    if (_phase == _Phase.hosting && !_started) Online.dropRoom(_code);
    _name.dispose();
    _join.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() => _phase = _Phase.connecting);
    final err = await Online.connect();
    if (!mounted) return;
    setState(() {
      _error = err ?? '';
      _phase = err == null ? _Phase.menu : _Phase.failed;
    });
  }

  bool _checkName() {
    final n = _name.text.trim();
    if (n.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Scegli un nome di almeno due lettere.',
              'Pick a name of at least two letters.'))));
      return false;
    }
    Store.setNickname(n.length > 16 ? n.substring(0, 16) : n);
    return true;
  }

  Future<void> _play(String code, int attempt) async {
    try {
      final match = await Online.enter(code);
      if (!mounted || attempt != _attempt) return;
      _started = true;
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => GameScreen(online: match)));
    } catch (e) {
      _fail('$e');
    }
  }

  void _fail(String e) {
    if (!mounted) return;
    setState(() {
      _error = e;
      _phase = _Phase.failed;
    });
  }

  Future<void> _quick() async {
    if (!_checkName()) return;
    final attempt = ++_attempt;
    setState(() => _phase = _Phase.searching);
    try {
      final code = await Online.quickMatch(Store.nickname);
      if (!mounted || attempt != _attempt) return;
      await _play(code, attempt);
    } catch (e) {
      _fail('$e');
    }
  }

  Future<void> _host() async {
    if (!_checkName()) return;
    final attempt = ++_attempt;
    try {
      final code = await Online.createRoom(Store.nickname);
      if (!mounted) return;
      setState(() {
        _code = code;
        _phase = _Phase.hosting;
      });
      await _play(code, attempt);
    } catch (e) {
      _fail('$e');
    }
  }

  Future<void> _enterCode() async {
    if (!_checkName()) return;
    final code = _join.text.trim().toUpperCase();
    if (code.length != 5) return;
    final attempt = ++_attempt;
    setState(() => _phase = _Phase.joining);
    try {
      final err = await Online.joinRoom(code, Store.nickname);
      if (!mounted) return;
      if (err != null) {
        setState(() => _phase = _Phase.menu);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(switch (err) {
          'full' => tr('La stanza è già piena.', 'That room is full.'),
          'self' => tr('È la tua stanza: mandala a qualcun altro.',
              'That’s your own room: send it to someone else.'),
          _ => tr('Nessuna stanza con questo codice.', 'No room with that code.'),
        })));
        return;
      }
      await _play(code, attempt);
    } catch (e) {
      _fail('$e');
    }
  }

  void _back() {
    if (_phase == _Phase.searching) Online.cancelQueue();
    if (_phase == _Phase.hosting) Online.dropRoom(_code);
    _attempt++;
    setState(() => _phase = _Phase.menu);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(tr('Sfida online', 'Online versus')),
            backgroundColor: Tint.sea),
        body: SeaBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: switch (_phase) {
                  _Phase.connecting => [
                      const SizedBox(height: 40),
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 16),
                      Center(
                          child: Text(tr('Mi collego…', 'Connecting…'),
                              style: bodyStyle)),
                    ],
                  _Phase.failed => [
                      Text(tr('Collegamento non riuscito', 'Couldn’t connect'),
                          style: titleStyle),
                      const SizedBox(height: 10),
                      Text(
                          tr('Controlla di essere in rete e riprova.',
                              'Check you are online and try again.'),
                          style: bodyStyle),
                      const SizedBox(height: 8),
                      Text(_error,
                          style: const TextStyle(color: Tint.soft, fontSize: 13)),
                      const SizedBox(height: 16),
                      BigButton(tr('Riprova', 'Try again'), onTap: _connect),
                    ],
                  _Phase.searching || _Phase.joining => [
                      const SizedBox(height: 40),
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                            _phase == _Phase.searching
                                ? tr('Cerco un’avversaria…', 'Looking for a rival…')
                                : tr('Entro nella stanza…', 'Joining the room…'),
                            style: bodyStyle),
                      ),
                      const SizedBox(height: 24),
                      BigButton(tr('Annulla', 'Cancel'),
                          color: Tint.panel, ink: Tint.text, onTap: _back),
                    ],
                  _Phase.hosting => [
                      Text(tr('La tua stanza', 'Your room'), style: titleStyle),
                      const SizedBox(height: 10),
                      Text(
                          tr('Manda questo codice a chi vuoi sfidare. La partita parte appena entra.',
                              'Send this code to whoever you want to challenge. The game starts as soon as they join.'),
                          style: bodyStyle),
                      const SizedBox(height: 16),
                      Center(
                        child: SelectableText(_code,
                            style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 6,
                                color: Tint.brass)),
                      ),
                      const SizedBox(height: 16),
                      BigButton(tr('Condividi il codice', 'Share the code'),
                          color: Tint.brass,
                          ink: Tint.onBrass, onTap: () {
                        Clipboard.setData(ClipboardData(text: _code));
                        Share.share(tr(
                            'Sfidami a Sottoghiaccio! Apri Sfida online, Entra con codice: $_code',
                            'Challenge me in Sottoghiaccio! Open Online versus, Join with code: $_code'));
                      }),
                      const SizedBox(height: 10),
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 10),
                      BigButton(tr('Annulla', 'Cancel'),
                          color: Tint.panel, ink: Tint.text, onTap: _back),
                    ],
                  _Phase.menu => [
                      Text(tr('Il tuo nome', 'Your name'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _name,
                        maxLength: 16,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          hintText: tr('Come ti vedono le avversarie',
                              'How rivals will see you'),
                          filled: true,
                          fillColor: Tint.deep,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      BigButton(tr('Partita veloce', 'Quick match'),
                          onTap: _quick),
                      const SizedBox(height: 6),
                      Text(
                          tr('Gioca con chi sta cercando in questo momento.',
                              'Play whoever is searching right now.'),
                          style: const TextStyle(color: Tint.soft)),
                      const SizedBox(height: 22),
                      Text(tr('Con un’amica', 'With a friend'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      BigButton(tr('Crea una stanza', 'Create a room'),
                          color: Tint.brass, ink: Tint.onBrass, onTap: _host),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _join,
                              maxLength: 5,
                              textCapitalization: TextCapitalization.characters,
                              style: const TextStyle(
                                  fontSize: 20, letterSpacing: 4),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: tr('CODICE', 'CODE'),
                                filled: true,
                                fillColor: Tint.deep,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 120,
                            child: BigButton(tr('Entra', 'Join'),
                                color: Tint.panel,
                                ink: Tint.text,
                                onTap: _enterCode),
                          ),
                        ],
                      ),
                    ],
                },
              ),
            ),
          ),
        ),
      );
}
