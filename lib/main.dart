import 'package:flutter/material.dart';
import 'dart:ui';

/* ================= 步骤三：全局异常捕获（错误条展示，不再静默白屏） =================
 * 四段式记录（问题与调试节素材）：
 *   现象：断网时详情页静默白屏，后台 catch 了 print 了但界面毫无反应
 *   工具：DevTools 控制台日志 + FlutterError 回调
 *   原因：catch 里只 print 不 setState，没切错误态、没给重试入口
 *   修复：接住→界面反馈（错误占位+重试按钮），见 _ErrorBanner 与下文
 */
void main() {
  // 同步框架异常
  FlutterError.onError = (details) {
    debugPrint('[全局捕获-框架] ${details.exception}');
  };
  // 未捕获的异步/平台异常
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[全局捕获-异步] $error');
    return true; // true=已处理
  };
  runApp(const AnimateDebugApp());
}

/// 全局错误条：供页面把捕获到的异常显示为界面内错误条
class _ErrorBanner extends StatelessWidget {
  final String msg;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.msg, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.red[100],
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(child: Text('加载失败：$msg')),
          TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}

class AnimateDebugApp extends StatelessWidget {
  const AnimateDebugApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'animate_debug',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const FavoriteListPage(),
    );
  }
}

/* ================= 步骤一基线：收藏列表页 + 详情页（Hero封面） ================= */
/// 演示用图书数据（教学虚构）
class Book {
  final int id;
  final String title;
  final String author;
  final double rating;
  final Color coverColor;
  const Book(this.id, this.title, this.author, this.rating, this.coverColor);
}

const demoBooks = [
  Book(1, 'Flutter实战', 'wendux', 9.2, Colors.teal),
  Book(2, 'Dart语言之旅', 'Google', 8.5, Colors.indigo),
  Book(3, '算法导论', 'CLRS', 9.0, Colors.brown),
  Book(4, '移动应用开发实训', '雨课堂', 8.0, Colors.pink),
  Book(5, '设计模式', 'GoF', 8.8, Colors.orange),
  Book(6, '重构', 'Martin', 9.1, Colors.green),
];

class FavoriteListPage extends StatefulWidget {
  const FavoriteListPage({super.key});

  @override
  State<FavoriteListPage> createState() => _FavoriteListPageState();
}

class _FavoriteListPageState extends State<FavoriteListPage>
    with SingleTickerProviderStateMixin {
  // 修复：把动画控制器从 itemBuilder 内 new 出来 → 上提到 State 整页共享
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  )..forward();

  @override
  void dispose() {
    _c.dispose(); // 谁创建谁释放，防"controller still ticking after dispose"
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的收藏')),
      body: ListView.builder(
        itemCount: demoBooks.length,
        itemBuilder: (context, i) => BookRow(
          book: demoBooks[i],
          animation: _c, // 上提后整页共享一个控制器，滚动不再重建控制器
        ),
      ),
    );
  }
}

/// 单行卡片：点击进详情，封面用 Hero 共享元素过渡
class BookRow extends StatelessWidget {
  final Book book;
  final Animation<double> animation;
  const BookRow({super.key, required this.book, required this.animation});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FadeTransition(
        opacity: animation, // 整页共享控制器驱动，滚出滚回不再从头闪
        child: ListTile(
        // Hero 源页：tag 带条目编号，避免同屏多 Hero 张冠李戴
        leading: Hero(
          tag: 'cover-${book.id}',
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: book.coverColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('${book.id}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
        title: Text(book.title),
        subtitle: Text('${book.author}  ·  ★${book.rating}'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookDetailPage(book: book),
          ),
        ),
        ),
      ),
    );
  }
}

/// 详情页：Hero 目标页（同 tag）+ 渐显进入
/// 同时演示：模拟断网错误条 + 隐式动画（AnimatedContainer 展开收起）
class BookDetailPage extends StatefulWidget {
  final Book book;
  const BookDetailPage({super.key, required this.book});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  String? _error; // 断网时非空，显示错误条
  bool _expanded = false; // 隐式动画开关

  Future<void> _simulateLoad() async {
    setState(() => _error = null);
    await Future.delayed(const Duration(milliseconds: 600));
    // 故意抛异常：模拟断网加载失败
    if (!mounted) return;
    setState(() => _error = 'SocketException: 无网络（模拟）');
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: Column(
        children: [
          if (_error != null)
            _ErrorBanner(msg: _error!, onRetry: _simulateLoad),
          const SizedBox(height: 24),
          Center(
            child: Hero(
              tag: 'cover-${book.id}',
              child: Container(
                width: 160,
                height: 200,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: book.coverColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text('封面 ${book.id}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(book.title, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 8),
          Text('作者：${book.author}'),
          const SizedBox(height: 8),
          Text('评分：${book.rating}'),
          const SizedBox(height: 16),
          // 自主实践：隐式动画 AnimatedContainer——点击展开/收起简介
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: _expanded ? 320 : 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _expanded ? Colors.teal[50] : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _expanded
                    ? '简介：《${book.title}》是 ${book.author} 所著的教学图书，评分 ${book.rating}。'
                    : '点击展开简介',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _simulateLoad,
            icon: const Icon(Icons.wifi_off),
            label: const Text('模拟断网加载'),
          ),
        ],
      ),
    );
  }
}
