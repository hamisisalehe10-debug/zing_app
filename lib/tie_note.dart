import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TieNote extends StatefulWidget {
  final String url;
  final String bar;
  final void Function(String)? onAct;
  final void Function(double)? onScroll;
  const TieNote({super.key, required this.url, this.bar = '{"b":[]}', this.onAct, this.onScroll});
  @override
  State<TieNote> createState() => _TieNoteState();
}

class _TieNoteState extends State<TieNote> {
  late final WebViewController _c;
  bool _ready = false;

  static const _js = r'''
(function(){
 var B=__BAR__;
 var n=document.querySelector(".notes");
 if(!n||window.__zb)return; window.__zb=1;
 var w=document.createElement("div");
 w.style.cssText="margin:28px 0 40px;font-family:Poppins,sans-serif";
 var row=document.createElement("div");
 row.style.cssText="display:flex;justify-content:space-between;gap:12px;margin-top:16px";
 var hn=0;
 B.b.forEach(function(x){
  var a=document.createElement("div");
  if(x.k==="none"){a.style.cssText="flex:1";row.appendChild(a);return;}
  var full=(x.k==="x3"||x.k==="quiz");
  a.style.cssText="background:"+(full?B.q:B.n)+";color:#fff;border-radius:14px;-webkit-tap-highlight-color:transparent;text-align:center;font-weight:600;"+(full?"font-size:17px;padding:12px 40px;display:block;width:max-content;margin:8px auto 0":"font-size:18px;padding:12px 28px");
  a.textContent=x.t;
  if(full)w.appendChild(a);else{hn++;row.appendChild(a);}
  a.addEventListener("click",function(){N.postMessage(x.k);});
 });
 if(hn>0)w.appendChild(row);
 n.appendChild(w);
 var lng=false;
 function chk(){lng=document.documentElement.scrollHeight>window.innerHeight*2.5;}
 setTimeout(chk,800);setTimeout(chk,2500);
 window.addEventListener("scroll",function(){if(lng)N.postMessage("S:"+window.scrollY);},{passive:true});
})();
''';

  @override
  void initState() {
    super.initState();
    final base = widget.url.split('?').first;
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel('N', onMessageReceived: (m) {
        final s = m.message;
        if (s.startsWith('S:')) {
          widget.onScroll?.call(double.tryParse(s.substring(2)) ?? 0);
        } else {
          widget.onAct?.call(s);
        }
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (!mounted) return;
          setState(() => _ready = true);
          _c.runJavaScript(_js.replaceFirst('__BAR__', widget.bar));
        },
        onNavigationRequest: (r) =>
            r.url.startsWith(base) || r.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        WebViewWidget(controller: _c),
        if (!_ready)
          Positioned.fill(
              child: Container(
                  color: const Color(0xFFFBFCFE),
                  child: const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF56ADE8))))),
      ]);
}
