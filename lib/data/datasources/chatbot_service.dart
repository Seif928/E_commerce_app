import 'dart:convert';
import 'dart:io';

import 'package:e_commerce_app/data/datasources/api_paths.dart';
import 'package:e_commerce_app/data/datasources/firestore_services.dart';
import 'package:e_commerce_app/data/repositories/auth_repository_impl.dart';
import 'package:e_commerce_app/data/repositories/cart_repository_impl.dart';
import 'package:e_commerce_app/data/repositories/home_repository_impl.dart';
import 'package:e_commerce_app/domain/entities/chat_message.dart';
import 'package:e_commerce_app/domain/entities/product.dart';
import 'package:e_commerce_app/domain/repositories/auth_repository.dart';
import 'package:e_commerce_app/domain/repositories/cart_repository.dart';
import 'package:e_commerce_app/domain/repositories/home_repository.dart';

class ChatbotReply {
  final String text;
  final List<Product> products;
  final ChatActionType actionType;

  const ChatbotReply({
    required this.text,
    this.products = const [],
    this.actionType = ChatActionType.none,
  });
}

/// Smart shopping assistant powered by live catalog, Firestore user data,
/// and optional Gemini API when GEMINI_API_KEY is provided via --dart-define.
class ChatbotService {
  ChatbotService({
    HomeRepository? homeRepository,
    CartRepository? cartRepository,
    AuthRepository? authRepository,
    FirestoreServices? firestoreServices,
  }) : _homeRepository = homeRepository ?? HomeRepositoryImpl(),
       _cartRepository = cartRepository ?? CartRepositoryImpl(),
       _authRepository = authRepository ?? AuthRepositoryImpl(),
       _firestoreServices = firestoreServices ?? FirestoreServices.instance;

  final HomeRepository _homeRepository;
  final CartRepository _cartRepository;
  final AuthRepository _authRepository;
  final FirestoreServices _firestoreServices;

  static const String _geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const Map<String, List<String>> _arabicKeywordMap = {
    'حذاء': ['shoe', 'shoes', 'sneaker', 'nike'],
    'احذية': ['shoe', 'shoes', 'sneaker'],
    'جزمة': ['shoe', 'shoes', 'sneaker'],
    'كوتشي': ['shoe', 'shoes', 'sneaker', 'nike'],
    'ساعة': ['watch', 'watches'],
    'ساعات': ['watch', 'watches'],
    'عطر': ['fragrance', 'perfume', 'ck', 'dior', 'chanel'],
    'برفان': ['fragrance', 'perfume'],
    'لابتوب': ['laptop', 'macbook', 'laptops'],
    'كمبيوتر': ['laptop', 'macbook'],
    'موبايل': ['phone', 'smartphone', 'iphone', 'samsung'],
    'تليفون': ['phone', 'smartphone'],
    'تيشيرت': ['shirt', 'shirts', 'top'],
    'قميص': ['shirt', 'shirts'],
    'ملابس': ['shirt', 'dress', 'top', 'cloth'],
    'فستان': ['dress', 'dresses'],
    'مكياج': ['beauty', 'mascara', 'lipstick', 'eyeshadow'],
    'تجميل': ['beauty', 'skincare'],
    'اثاث': ['furniture', 'bed', 'sofa', 'chair'],
    'شنطة': ['bag', 'bags', 'handbag'],
    'بقالة': ['groceries', 'apple', 'food'],
  };

  bool _looksArabic(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  String _normalizeArabic(String text) {
    return text
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
  }

  Future<ChatbotReply> respond(String userMessage, {required bool isArabicLocale}) async {
    final trimmed = userMessage.trim();
    final lower = _normalizeArabic(trimmed.toLowerCase());
    final useArabic = _looksArabic(trimmed) || isArabicLocale;

    // 1. Order tracking intent
    if (_matchesAny(lower, ['طلب', 'اوردر', 'شحن', 'توصيل', 'تتبع', 'order', 'track', 'delivery'])) {
      return _handleOrderIntent(useArabic);
    }

    // 2. Cart intent
    if (_matchesAny(lower, ['سلة', 'عربة', 'كارت', 'cart', 'bag'])) {
      return _handleCartIntent(useArabic);
    }

    // 3. Size guide intent
    if (_matchesAny(lower, ['مقاس', 'مقاسات', 'سايز', 'size', 'sizing', 'xl'])) {
      return ChatbotReply(
        text: useArabic
            ? 'دليل المقاسات عندنا:\n'
                '• S: يناسب وزن 50 – 62 كجم\n'
                '• M: يناسب وزن 63 – 74 كجم\n'
                '• L: يناسب وزن 75 – 86 كجم\n'
                '• XL: يناسب وزن 87 – 100 كجم\n\n'
                'لو بتفضل اللبس الواسع، أنصحك تختار مقاس أكبر درجة.'
            : 'Here is our quick size guide:\n'
                '• S: 50 – 62 kg\n'
                '• M: 63 – 74 kg\n'
                '• L: 75 – 86 kg\n'
                '• XL: 87 – 100 kg\n\n'
                'If you prefer a relaxed fit, we recommend sizing up.',
      );
    }

    // 4. Return / Payment policy intent
    if (_matchesAny(lower, ['استرجاع', 'استبدال', 'دفع', 'فيزا', 'كاش', 'return', 'refund', 'payment', 'policy'])) {
      return ChatbotReply(
        text: useArabic
            ? 'سياسة المتجر:\n'
                '• الاستبدال والاسترجاع متاح خلال 14 يوم من الاستلام بشرط وجود المنتج بحالته الأصلية.\n'
                '• طرق الدفع المتاحة: البطاقات البنكية (Visa / Mastercard) أو الدفع عند الاستلام.\n'
                '• التوصيل بيستغرق من 2 إلى 4 أيام عمل.'
            : 'Store Policy:\n'
                '• Free returns & exchanges within 14 days in original condition.\n'
                '• Payment methods: Credit/Debit cards or Cash on Delivery.\n'
                '• Standard delivery takes 2–4 business days.',
      );
    }

    // 5. Greeting intent
    if (_matchesAny(lower, ['اهلا', 'مرحبا', 'السلام', 'ازيك', 'صباح', 'مساء', 'hi', 'hello', 'hey'])) {
      return ChatbotReply(
        text: useArabic
            ? 'أهلاً بك! أنا مساعد التسوق الذكي 👋\n'
                'أقدر أساعدك في:\n'
                '• ترشيح منتجات حسب ميزانيتك (مثلاً: "عطور تحت 60")\n'
                '• تتبع حالة طلبك\n'
                '• معرفة محتويات السلة أو دليل المقاسات'
            : 'Hello! I am your Smart Shopping Assistant 👋\n'
                'I can help you with:\n'
                '• Finding products by keyword or budget (e.g. "shoes under 150")\n'
                '• Tracking your latest order\n'
                '• Checking your cart or size guide',
      );
    }

    // 6. Product search / recommendations
    final products = await _homeRepository.fetchProducts();
    final matched = _searchProducts(lower, products);

    // Optional Gemini enhancement when API key is configured
    if (_geminiApiKey.isNotEmpty) {
      final geminiText = await _askGemini(trimmed, matched, useArabic);
      if (geminiText != null && geminiText.isNotEmpty) {
        return ChatbotReply(text: geminiText, products: matched);
      }
    }

    if (matched.isNotEmpty) {
      return ChatbotReply(
        text: useArabic
            ? 'لقيت لك ${matched.length} منتجات مناسبة لطلبك، اضغط على أي منتج لعرض التفاصيل:'
            : 'I found ${matched.length} products matching your request. Tap any item to view details:',
        products: matched,
      );
    }

    // Top-rated fallback suggestions
    if (_matchesAny(lower, ['افضل', 'عروض', 'مقترح', 'ترشيح', 'top', 'best', 'deal', 'recommend', 'offer'])) {
      final topRated = [...products]
        ..sort((a, b) => b.averageRate.compareTo(a.averageRate));
      final picks = topRated.take(4).toList();
      return ChatbotReply(
        text: useArabic
            ? 'دي أعلى المنتجات تقييماً عندنا حالياً:'
            : 'Here are our top-rated picks right now:',
        products: picks,
      );
    }

    return ChatbotReply(
      text: useArabic
          ? 'مش متأكد إني فهمت طلبك بالكامل. جرب تكتب اسم منتج (زي: "ساعة" أو "لابتوب تحت 2000")، أو اسألني عن "تتبع طلبي" أو "المقاسات".'
          : 'I could not find an exact match. Try searching for a product (e.g. "watch" or "shoes under 150"), or ask about "track my order" or "size guide".',
    );
  }

  Future<ChatbotReply> _handleOrderIntent(bool useArabic) async {
    final userId = _authRepository.currentUserId;
    if (userId == null) {
      return ChatbotReply(
        text: useArabic
            ? 'من فضلك سجل دخول أولاً عشان أقدر أراجع حالة طلباتك.'
            : 'Please sign in first so I can check your order status.',
      );
    }

    try {
      final orders = await _firestoreServices.getCollection<Map<String, dynamic>>(
        path: ApiPaths.orders(userId),
        builder: (data, docId) => {...data, 'id': docId},
      );

      if (orders.isEmpty) {
        return ChatbotReply(
          text: useArabic
              ? 'مفيش طلبات مسجلة على حسابك حالياً. تقدر تتصفح المنتجات وتبدأ أول طلب!'
              : 'You do not have any orders yet. Browse our catalog to place your first order!',
        );
      }

      final latest = orders.last;
      final orderId = latest['id']?.toString() ?? '-';
      final status = latest['status']?.toString() ?? (useArabic ? 'قيد التجهيز' : 'Processing');
      final total = latest['totalAmount'] ?? latest['total'] ?? latest['price'];
      final totalStr = total != null ? '\$${(total as num).toStringAsFixed(2)}' : '';

      return ChatbotReply(
        text: useArabic
            ? 'تفاصيل أحدث طلب لك (#$orderId):\n'
                '• الحالة: $status\n'
                '${totalStr.isNotEmpty ? '• الإجمالي: $totalStr\n' : ''}'
                '• إجمالي عدد طلباتك: ${orders.length}'
            : 'Your latest order (#$orderId):\n'
                '• Status: $status\n'
                '${totalStr.isNotEmpty ? '• Total: $totalStr\n' : ''}'
                '• Total orders on account: ${orders.length}',
      );
    } catch (_) {
      return ChatbotReply(
        text: useArabic
            ? 'حصلت مشكلة أثناء جلب بيانات الطلبات، حاول مرة أخرى.'
            : 'Could not load your orders right now. Please try again.',
      );
    }
  }

  Future<ChatbotReply> _handleCartIntent(bool useArabic) async {
    final userId = _authRepository.currentUserId;
    if (userId == null) {
      return ChatbotReply(
        text: useArabic
            ? 'سجل دخول عشان أقدر أعرض لك محتويات السلة.'
            : 'Please sign in to view your cart summary.',
      );
    }

    try {
      final items = await _cartRepository.fetchCartItems(userId);
      if (items.isEmpty) {
        return ChatbotReply(
          text: useArabic
              ? 'سلة التسوق فاضية حالياً. تحب أرشحلك منتجات مميزة؟'
              : 'Your cart is currently empty. Would you like some product recommendations?',
        );
      }

      final totalCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
      final totalPrice = items.fold<double>(
        0,
        (sum, item) => sum + (item.product.price * item.quantity),
      );

      return ChatbotReply(
        text: useArabic
            ? 'عندك $totalCount منتج في السلة بإجمالي \$${totalPrice.toStringAsFixed(2)}.'
            : 'You have $totalCount item(s) in your cart totaling \$${totalPrice.toStringAsFixed(2)}.',
        actionType: ChatActionType.openCart,
      );
    } catch (_) {
      return ChatbotReply(
        text: useArabic
            ? 'تعذر قراءة السلة حالياً، حاول مرة أخرى.'
            : 'Could not read your cart right now. Please try again.',
      );
    }
  }

  List<Product> _searchProducts(String lowerQuery, List<Product> products) {
    if (products.isEmpty) return const [];

    // Extract optional max price from query like "under 100" or "تحت 50" or "اقل من 200"
    double? maxPrice;
    final priceMatch = RegExp(
      r'(?:under|below|less than|تحت|اقل من|أقل من)\s*\$?\s*(\d+(?:\.\d+)?)',
    ).firstMatch(lowerQuery);
    if (priceMatch != null) {
      maxPrice = double.tryParse(priceMatch.group(1) ?? '');
    }

    // Expand Arabic keywords to English catalog terms
    final searchTerms = <String>{};
    for (final entry in _arabicKeywordMap.entries) {
      if (lowerQuery.contains(_normalizeArabic(entry.key))) {
        searchTerms.addAll(entry.value);
      }
    }

    // Add raw English words (>2 chars) excluding stop words
    const stopWords = {
      'the', 'for', 'and', 'with', 'under', 'below', 'less', 'than',
      'want', 'need', 'show', 'find', 'me', 'buy', 'price', 'cheap',
    };
    for (final word in lowerQuery.split(RegExp(r'\s+'))) {
      final clean = word.replaceAll(RegExp(r'[^a-z0-9]'), '');
      if (clean.length >= 3 && !stopWords.contains(clean)) {
        searchTerms.add(clean);
      }
    }

    final filtered = products.where((p) {
      if (maxPrice != null && p.price > maxPrice) return false;
      if (searchTerms.isEmpty) return maxPrice != null;
      final haystack = '${p.name} ${p.category} ${p.description}'.toLowerCase();
      return searchTerms.any((term) => haystack.contains(term));
    }).toList();

    filtered.sort((a, b) => b.averageRate.compareTo(a.averageRate));
    return filtered.take(5).toList();
  }

  bool _matchesAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  Future<String?> _askGemini(
    String userMessage,
    List<Product> matchedProducts,
    bool useArabic,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey',
      );
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;

      final catalogSummary = matchedProducts
          .map((p) => '${p.name} (\$${p.price}, ${p.category}, rate ${p.averageRate})')
          .join('; ');

      final prompt =
          'You are a concise, friendly shopping assistant for an e-commerce app. '
          'Reply in ${useArabic ? "Egyptian Arabic" : "English"}. '
          '${catalogSummary.isNotEmpty ? "Relevant store products: $catalogSummary." : ""} '
          'User message: $userMessage';

      request.write(jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }));

      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) return null;
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) return null;
      final parts = candidates.first['content']?['parts'] as List?;
      if (parts == null || parts.isEmpty) return null;
      return parts.first['text']?.toString().trim();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
