import 'stats.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'api.dart';
import 'widgets.dart';

// ---- tweak here ----
const int kFlipMs = 500; // how long one page turn takes
const int kHoldMs = 1500; // how long a cover stays before it turns (0 = non-stop)
const bool kBookStyle = true; // true: cover opens like a book page, false: card flip

const Color _navy = Color(0xFF101F35);
const Color _gold = Color(0xFFD4A52A);
const String _tieLogo =
    'https://ik.imagekit.io/ufntlgqjp/logo.png?updatedAt=1757099142195';
const String _haswaLogo =
    'https://ik.imagekit.io/ufntlgqjp/file_0000000051b871fb99a404b84a6d5fff.png?updatedAt=1762351679426';
const List<String> _slides = [
  'https://ik.imagekit.io/ufntlgqjp/67739b8bd52cc.jpg?updatedAt=1757085639856',
  'https://ik.imagekit.io/ufntlgqjp/6773ec2c1484f.jpg?updatedAt=1757086125252',
  'https://ik.imagekit.io/ufntlgqjp/6773eb2cb690a.jpg?updatedAt=1757085645472',
  'https://ik.imagekit.io/ufntlgqjp/6773e91950447.jpg?updatedAt=1757085639103',
  'https://ik.imagekit.io/ufntlgqjp/67739e6279899.jpg?updatedAt=1757085637775',
];

class BookItem {
  final String title, author, cover, url;
  const BookItem(this.title, this.author, this.cover, this.url);
}

class BooksData {
  final String title, logoLeft, logoRight;
  final List<String> slides;
  final List<BookItem> books;
  const BooksData(
      {required this.title,
      required this.logoLeft,
      required this.logoRight,
      required this.slides,
      required this.books});

  static const BooksData defaults = BooksData(
    title: 'HaSwa Digital with TIE LIBRARY',
    logoLeft: _tieLogo,
    logoRight: _haswaLogo,
    slides: _slides,
    books: [
      BookItem(
          'Human Slaveness and Development in Africa',
          'Hamis Salehe Mohamedey',
          'https://ik.imagekit.io/ufntlgqjp/Screenshot_20251104-132758.png?updatedAt=1762252259874',
          'https://online.anyflip.com/gopjt/kpnn/mobile/index.html'),
      BookItem(
          'ICT AND CS',
          'Hamis Salehe Mohamedy',
          'https://ik.imagekit.io/ufntlgqjp/Screenshot_20261119-202658.png',
          'https://fliphtml5.com/nkohe/eopl/IT_and_Computer_science_/'),
    ],
  );

  static BooksData fromJson(Map<String, dynamic> d) {
    String s(dynamic v, String f) {
      final t = (v ?? '').toString();
      return t.isEmpty ? f : t;
    }

    final logos = d['logos'] is Map
        ? Map<String, dynamic>.from(d['logos'] as Map)
        : <String, dynamic>{};
    final sl = d['slides'] is List
        ? (d['slides'] as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final bk = d['books'] is List
        ? (d['books'] as List)
            .map((e) {
              final m = Map<String, dynamic>.from(e as Map);
              return BookItem(s(m['title'], ''), s(m['author'], ''),
                  s(m['cover'], ''), s(m['url'], ''));
            })
            .where((b) => b.title.isNotEmpty && b.url.isNotEmpty)
            .toList()
        : <BookItem>[];
    return BooksData(
        title: s(d['title'], defaults.title),
        logoLeft: s(logos['left'], _tieLogo),
        logoRight: s(logos['right'], _haswaLogo),
        slides: sl.isEmpty ? _slides : sl,
        books: bk.isEmpty ? defaults.books : bk);
  }
}

Future<BooksData> loadBooks() async {
  final d = await Api.get('/api/books.php');
  if (d['ok'] == true) {
    try {
      return BooksData.fromJson(d);
    } catch (_) {}
  }
  return BooksData.defaults;
}

Widget _net(String url,
        {double? h,
        double? w,
        BoxFit fit = BoxFit.contain,
        String? fallbackAsset}) =>
    Image.network(url, height: h, width: w, fit: fit,
        errorBuilder: (c, e, s) => fallbackAsset != null
            ? Image.asset(fallbackAsset,
                height: h,
                width: w,
                fit: fit,
                errorBuilder: (c, e, s) => SizedBox(height: h, width: w))
            : Container(
                height: h,
                width: w,
                color: const Color(0xFFEFF2F5),
                child: const Center(
                    child: Icon(Icons.menu_book_rounded,
                        color: Color(0xFFAFB8C2), size: 40))));

/// Books icon for the home header (sits under the profile picture).
class BooksButton extends StatelessWidget {
  const BooksButton({super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const BooksIntroScreen())),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
              color: const Color(0xFFE6F8F2),
              shape: BoxShape.circle,
              border: Border.all(color: ZTheme.accent.value, width: 2)),
          child: Icon(Icons.menu_book_rounded, color: ZTheme.accent.value, size: 26),
        ),
      );
}

// ---------------- intro page: logos, title, flip slideshow ----------------

class _OldBooksIntro extends StatefulWidget {
  const _OldBooksIntro({super.key});
  @override
  State<_OldBooksIntro> createState() => _IntroState();
}

class _IntroState extends State<_OldBooksIntro> {
  BooksData data = BooksData.defaults;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await loadBooks();
    if (mounted) setState(() => data = d);
  }

  Widget _logo(String url, String asset) => SizedBox(
      width: 64, height: 64, child: _net(url, h: 64, w: 64, fallbackAsset: asset));

  Widget _letterhead() => Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(children: [
            _logo(data.logoLeft, 'assets/partners/tie.png'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(data.title.replaceFirst(' with ', '\nwith '),
                    textAlign: TextAlign.center,
                    style: zt(20, w: FontWeight.w900, c: _navy, h: 1.2)
                        .copyWith(letterSpacing: 0.4)),
              ),
            ),
            _logo(data.logoRight, 'assets/partners/haswa.png'),
          ]),
        ),
        Container(height: 4, color: _navy),
        Container(height: 3, color: _gold),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(children: [
            SizedBox(
              height: 44,
              child: Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy)),
              ]),
            ),
            _letterhead(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
                child: Column(children: [
                  FlipSlideshow(urls: data.slides),
                  const SizedBox(height: 30),
                  ZBtn('Get started',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => BooksLibraryScreen(data: data)))),
                ]),
              ),
            ),
          ]),
        ),
      );
}

class FlipSlideshow extends StatefulWidget {
  final List<String> urls;
  const FlipSlideshow({super.key, required this.urls});
  @override
  State<FlipSlideshow> createState() => _FlipState();
}

class _FlipState extends State<FlipSlideshow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: kFlipMs));
  int cur = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final u in widget.urls) {
      precacheImage(NetworkImage(u), context, onError: (e, s) {});
    }
  }

  void _schedule() {
    _t?.cancel();
    if (widget.urls.length < 2) return;
    _t = Timer(const Duration(milliseconds: kHoldMs), () async {
      if (!mounted) return;
      await _c.forward(from: 0);
      if (!mounted) return;
      setState(() {
        cur = (cur + 1) % widget.urls.length;
        _c.value = 0;
      });
      _schedule();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  Widget _img(int i) => Image.network(widget.urls[i],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (c, e, s) => Container(
          color: const Color(0xFFEFF2F5),
          child: const Center(
              child: Icon(Icons.menu_book_rounded,
                  size: 48, color: Color(0xFFAFB8C2)))));

  Widget _frame(int n) {
    final nxt = (cur + 1) % n;
    final t = _c.value;
    if (t <= 0 || n < 2) return _img(cur);
    if (kBookStyle) {
      final a = t * math.pi / 2;
      final shade = t.clamp(0.0, 1.0).toDouble();
      return Stack(fit: StackFit.expand, children: [
        _img(nxt),
        Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(-a),
          child: Stack(fit: StackFit.expand, children: [
            _img(cur),
            Container(color: Colors.black.withAlpha((shade * 110).round())),
          ]),
        ),
      ]);
    }
    final a = t * math.pi;
    return a < math.pi / 2
        ? Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..rotateY(a),
            child: _img(cur))
        : Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..rotateY(a - math.pi),
            child: _img(nxt));
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.urls.length;
    if (n == 0) return const SizedBox.shrink();
    final w = math.min(MediaQuery.of(context).size.width * 0.72, 300.0);
    return Container(
      width: w,
      height: w * 1.33,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x40000000), blurRadius: 18, offset: Offset(0, 8))
          ]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AnimatedBuilder(animation: _c, builder: (context, _) => _frame(n)),
      ),
    );
  }
}

// ---------------- library: 3 columns of books ----------------

class BooksLibraryScreen extends StatefulWidget {
  final BooksData data;
  const BooksLibraryScreen({super.key, required this.data});
  @override
  State<BooksLibraryScreen> createState() => _LibState();
}

class _LibState extends State<BooksLibraryScreen> {
  late BooksData data = widget.data;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final d = await loadBooks();
    if (mounted) setState(() => data = d);
  }

  Widget _card(BookItem b, double w) => GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => BookReaderScreen(title: b.title, url: b.url))),
        child: SizedBox(
          width: w,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))
                  ]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: _net(b.cover,
                      fit: BoxFit.cover, w: double.infinity, h: double.infinity),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(b.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: zt(13, w: FontWeight.w900, c: _navy, h: 1.2)),
            const SizedBox(height: 3),
            Text(b.author,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: zt(11, w: FontWeight.w600, c: const Color(0xFF6B7785))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(children: [
            Container(
              padding: const EdgeInsets.fromLTRB(4, 6, 16, 10),
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFE5E5E5), width: 2))),
              child: Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _navy)),
                Icon(Icons.menu_book_rounded, color: ZTheme.accent.value, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Zing Books', style: zt(22, w: FontWeight.w900, c: _navy)),
                    Text('From HaSwa Digital and TIE',
                        style: zt(12, w: FontWeight.w700, c: const Color(0xFF6B7785))),
                  ]),
                ),
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                child: LayoutBuilder(builder: (c, box) {
                  const gap = 12.0;
                  final w = (box.maxWidth - gap * 2) / 3;
                  return Wrap(spacing: gap, runSpacing: 20, children: [
                    for (final b in data.books) _card(b, w),
                  ]);
                }),
              ),
            ),
          ]),
        ),
      );
}

// ---------------- reading page: the flipbook ----------------

class BookReaderScreen extends StatefulWidget {
  final String title, url;
  const BookReaderScreen({super.key, required this.title, required this.url});
  @override
  State<BookReaderScreen> createState() => _ReaderState();
}

class _ReaderState extends State<BookReaderScreen> {
  late final WebViewController _wc;
  int progress = 0;

  @override
  void initState() {
    super.initState();
    final host0 = Uri.tryParse(widget.url)?.host ?? '';
    _wc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => progress = p);
        },
        onNavigationRequest: (r) {
          if (!r.isMainFrame) return NavigationDecision.navigate;
          final h = Uri.tryParse(r.url)?.host ?? '';
          final ok = h.endsWith('anyflip.com') ||
              h.endsWith('fliphtml5.com') ||
              (host0.isNotEmpty && h.endsWith(host0));
          return ok ? NavigationDecision.navigate : NavigationDecision.prevent;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: _navy),
          title: Text(widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: zt(17, w: FontWeight.w900, c: _navy)),
          actions: [
            IconButton(
                tooltip: 'Reload',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _wc.reload()),
          ],
        ),
        body: Stack(children: [
          WebViewWidget(controller: _wc),
          if (progress < 100)
            LinearProgressIndicator(
                value: progress / 100,
                minHeight: 3,
                color: ZTheme.accent.value,
                backgroundColor: const Color(0xFFE5E5E5)),
        ]),
      );
}


// ---------------- Books page: TIE-style library (web) ----------------
class BooksIntroScreen extends StatefulWidget {
  const BooksIntroScreen({super.key});
  @override
  State<BooksIntroScreen> createState() => _BooksWebState();
}

class _BooksWebState extends State<BooksIntroScreen> {
  late final WebViewController _wc;
  int _p = 0;
  @override
  void initState() {
    super.initState();
    _wc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF2F8FF))
      ..setNavigationDelegate(NavigationDelegate(onProgress: (p) {
        if (mounted) setState(() => _p = p);
      }))
      ..loadRequest(Uri.parse('https://zingapp.alwaysdata.net/lib.php'));
  }

  Future<bool> _back() async {
    if (await _wc.canGoBack()) {
      await _wc.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => WillPopScope(
        onWillPop: _back,
        child: Scaffold(
          backgroundColor: const Color(0xFFF2F8FF),
          appBar: AppBar(
            backgroundColor: const Color(0xFF6CB4E8),
            elevation: 0,
            centerTitle: true,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text('HaSwa E-Library',
                style: zt(20, w: FontWeight.w900, c: Colors.white)),
          ),
          body: Stack(children: [
            WebViewWidget(controller: _wc),
            if (_p < 100)
              LinearProgressIndicator(
                  value: _p / 100,
                  minHeight: 3,
                  color: ZTheme.accent.value,
                  backgroundColor: const Color(0xFFE5E5E5)),
          ]),
        ),
      );
}
