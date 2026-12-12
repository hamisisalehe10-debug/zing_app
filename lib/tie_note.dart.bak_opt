import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TieNote extends StatefulWidget {
  final String url;
  final String bar;
  final void Function(String) onAct;
  final void Function(double) onScroll;
  const TieNote({super.key, required this.url, this.bar = '{"b":[]}', required this.onAct, required this.onScroll});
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
 row.style.cssText="display:flex;gap:12px;margin-top:16px";
 var hn=0;
 B.b.forEach(function(x){
  var a=document.createElement("div");
  if(x.k==="none"){a.style.cssText="flex:1";row.appendChild(a);return;}
  var full=(x.k==="x3"||x.k==="quiz");
  a.style.cssText="background:"+(full?B.q:B.n)+";color:#fff;border-radius:14px;-webkit-tap-highlight-color:transparent;"+(full?"text-align:center;font-weight:600;font-size:17px;padding:14px;margin-top:8px":"flex:1;min-width:0;padding:12px;text-align:"+(x.k==="next"?"right":"left"));
  if(full){a.textContent=x.t;w.appendChild(a);}
  else{
   hn++;
   var l=document.createElement("div");l.textContent=x.t;l.style.cssText="font-size:12px;font-weight:600;opacity:.75";
   var t=document.createElement("div");t.textContent=x.s;t.style.cssText="font-size:14px;font-weight:700;line-height:1.35;margin-top:2px;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden";
   a.appendChild(l);a.appendChild(t);
   if(x.u){var u=document.createElement("div");u.textContent=x.u;u.style.cssText="font-size:11px;font-weight:500;opacity:.75;margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis";a.appendChild(u);}
   row.appendChild(a);
  }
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
          widget.onScroll(double.tryParse(s.substring(2)) ?? 0);
        } else {
          widget.onAct(s);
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
