import 'package:flutter/material.dart';

void main() => runApp(const AnimateDebugApp());

class AnimateDebugApp extends StatelessWidget {
  const AnimateDebugApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
class BookDetailPage extends StatelessWidget {
  final Book book;
  const BookDetailPage({super.key, required this.book});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: Column(
        children: [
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
        ],
      ),
    );
  }
}
