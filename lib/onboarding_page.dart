import 'package:flutter/material.dart';

const String guarDatosAppVersion = '0.1.0';
const String guarDatosBuildNumber = '1';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onFinished});
  final Future<void> Function() onFinished;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pager = PageController();
  int _page = 0;
  bool _finishing = false;

  static const _mint = Color(0xFF19B7A5);
  static const _deep = Color(0xFF087F88);

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_page < 2) {
      await _pager.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      await widget.onFinished();
    } catch (_) {
      if (mounted) setState(() => _finishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 4),
              child: Row(
                children: [
                  _brandMark(),
                  const SizedBox(width: 10),
                  Text(
                    'GUARDATOS',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.2,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finishing ? null : _finish,
                    child: Text(_page == 2 ? 'Listo' : 'Saltar'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pager,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  _slide(
                    context,
                    eyebrow: 'TU ESPACIO PERSONAL',
                    title: 'Lo importante,\nsiempre a mano.',
                    body: 'Una cartera digital para reunir tus tarjetas y documentos en un solo lugar, con una experiencia clara y sencilla.',
                    art: const _OrbitArtwork(),
                  ),
                  _slide(
                    context,
                    eyebrow: 'TODO EN SU LUGAR',
                    title: 'Cuatro espacios.\nTu mundo organizado.',
                    body: 'Guarda varias tarjetas bancarias, tu identidad, datos de salud y documentos de conducción. Entra a cada colección con un deslizamiento.',
                    art: const _CollectionArtwork(),
                  ),
                  _slide(
                    context,
                    eyebrow: 'PRIVACIDAD BAJO TU CONTROL',
                    title: 'Tus datos son tuyos.',
                    body: 'Consulta, edita y comparte solo cuando lo necesites. Activa una contraseña desde los ajustes para añadir una capa de protección.',
                    art: const _PrivacyArtwork(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final active = index == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active ? _mint : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _finishing ? null : _next,
                      style: FilledButton.styleFrom(
                        backgroundColor: _deep,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: _finishing
                          ? const SizedBox(
                              width: 21,
                              height: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _page == 2 ? 'Entrar a GuarDatos' : 'Continuar',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                const Icon(Icons.arrow_forward_rounded, size: 19),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Una creación de Noriel Morales',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Versión $guarDatosAppVersion  ·  Compilación $guarDatosBuildNumber',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant.withOpacity(.75),
                      fontSize: 10,
                      letterSpacing: .4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brandMark() => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_mint, _deep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.shield_moon_rounded, color: Colors.white, size: 21),
      );

  Widget _slide(
    BuildContext context, {
    required String eyebrow,
    required String title,
    required String body,
    required Widget art,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 12, 25, 8),
      child: Column(
        children: [
          Expanded(
            flex: 11,
            child: Center(child: art),
          ),
          Expanded(
            flex: 9,
            child: Align(
              alignment: Alignment.topLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF19B7A5).withOpacity(.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      eyebrow,
                      style: const TextStyle(
                        color: _deep,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text(
                    title,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 34,
                      height: 1.08,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    body,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 14,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitArtwork extends StatelessWidget {
  const _OrbitArtwork();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        height: 300,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 270,
              height: 270,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF19B7A5).withOpacity(.15), width: 1.5),
              ),
            ),
            Container(
              width: 218,
              height: 218,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF19B7A5).withOpacity(.24), width: 1.5),
              ),
            ),
            Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF19B7A5), Color(0xFF087F88)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF19B7A5).withOpacity(.3), blurRadius: 35, spreadRadius: 2),
                ],
              ),
              child: const Icon(Icons.shield_rounded, color: Colors.white, size: 78),
            ),
            const Positioned(
              top: 24,
              right: 48,
              child: _OrbitToken(icon: Icons.credit_card_rounded, color: Color(0xFFEF9A55)),
            ),
            const Positioned(
              bottom: 36,
              left: 25,
              child: _OrbitToken(icon: Icons.badge_rounded, color: Color(0xFF4D8FB2)),
            ),
            const Positioned(
              bottom: 34,
              right: 30,
              child: _OrbitToken(icon: Icons.health_and_safety_rounded, color: Color(0xFF5D9C72)),
            ),
            const Positioned(
              top: 72,
              left: 27,
              child: _OrbitToken(icon: Icons.directions_car_rounded, color: Color(0xFF9A7AC1)),
            ),
          ],
        ),
      );
}

class _OrbitToken extends StatelessWidget {
  const _OrbitToken({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: color.withOpacity(.35)),
          boxShadow: [
            BoxShadow(color: color.withOpacity(.16), blurRadius: 18, offset: const Offset(0, 7)),
          ],
        ),
        child: Icon(icon, color: color, size: 28),
      );
}

class _CollectionArtwork extends StatelessWidget {
  const _CollectionArtwork();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 290,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: -.13,
              child: _sampleCard(
                context,
                color: const Color(0xFF315E7C),
                icon: Icons.badge_rounded,
                title: 'IDENTIDAD',
              ),
            ),
            Transform.translate(
              offset: const Offset(18, 20),
              child: Transform.rotate(
                angle: .10,
                child: _sampleCard(
                  context,
                  color: const Color(0xFF367A58),
                  icon: Icons.health_and_safety_rounded,
                  title: 'SALUD',
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(-8, 62),
              child: Transform.rotate(
                angle: -.025,
                child: _sampleCard(
                  context,
                  color: const Color(0xFF087F88),
                  icon: Icons.credit_card_rounded,
                  title: 'TARJETAS',
                ),
              ),
            ),
          ],
        ),
      );

  Widget _sampleCard(
    BuildContext context, {
    required Color color,
    required IconData icon,
    required String title,
  }) =>
      Container(
        width: 220,
        height: 128,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, Color.lerp(color, Colors.black, .22)!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: color.withOpacity(.23), blurRadius: 22, offset: const Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: Colors.white, size: 27),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: 1.8,
              ),
            ),
            Container(
              width: 72,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.45),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      );
}

class _PrivacyArtwork extends StatelessWidget {
  const _PrivacyArtwork();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        height: 285,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 245,
              height: 245,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF19B7A5).withOpacity(.08),
              ),
            ),
            Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF19B7A5).withOpacity(.25), width: 2),
              ),
            ),
            Container(
              width: 148,
              height: 166,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF19B7A5), Color(0xFF087F88)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(36),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF19B7A5).withOpacity(.3), blurRadius: 35, offset: const Offset(0, 15)),
                ],
              ),
              child: const Icon(Icons.lock_rounded, color: Colors.white, size: 76),
            ),
            const Positioned(
              top: 35,
              right: 45,
              child: _PrivacyDot(icon: Icons.fingerprint_rounded),
            ),
            const Positioned(
              bottom: 28,
              left: 40,
              child: _PrivacyDot(icon: Icons.verified_user_rounded),
            ),
          ],
        ),
      );
}

class _PrivacyDot extends StatelessWidget {
  const _PrivacyDot({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 18, offset: const Offset(0, 7)),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF087F88), size: 29),
      );
}
