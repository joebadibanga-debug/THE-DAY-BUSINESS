import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_day_business_rdc/features/leads/visit_request_service.dart';
import 'package:the_day_business_rdc/screens/admin_field_missions_page.dart';
import 'package:the_day_business_rdc/screens/media_studio_page.dart';
import 'package:the_day_business_rdc/screens/field_missions_page.dart';
import 'package:the_day_business_rdc/widgets/marquee_slogan.dart';
import 'package:the_day_business_rdc/widgets/property_media_gallery.dart';
import 'package:url_launcher/url_launcher.dart';

const _productionSupabaseUrl = 'https://lerbxbrtbndnwdewvabi.supabase.co';
const _productionSupabasePublishableKey =
    'sb_publishable_vGOnlJvVa3qbDxdaKjVpJA_cVkwbU-p';
const _useSupabaseTest =
    bool.fromEnvironment('TDB_USE_SUPABASE_TEST', defaultValue: true);
const _testSupabaseUrl = String.fromEnvironment('TDB_SUPABASE_TEST_URL');
const _testSupabasePublishableKey =
    String.fromEnvironment('TDB_SUPABASE_TEST_PUBLISHABLE_KEY');
final supabase = Supabase.instance.client;

({String url, String publishableKey}) _resolveSupabaseConfig() {
  if (!_useSupabaseTest) {
    return (
      url: _productionSupabaseUrl,
      publishableKey: _productionSupabasePublishableKey,
    );
  }
  final testUrl = _testSupabaseUrl.trim();
  final testKey = _testSupabasePublishableKey.trim();
  final uri = Uri.tryParse(testUrl);
  final productionHost = Uri.parse(_productionSupabaseUrl).host.toLowerCase();
  if (testKey.isEmpty ||
      uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.host.toLowerCase() == productionHost) {
    throw StateError(
      'Le mode test exige une URL HTTPS et une clé publique d’un projet Supabase distinct.',
    );
  }
  return (url: testUrl, publishableKey: testKey);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  late final ({String url, String publishableKey}) config;
  try {
    config = _resolveSupabaseConfig();
  } on StateError catch (error) {
    runApp(SupabaseTestConfigRequired(message: error.message.toString()));
    return;
  }
  await Supabase.initialize(
    url: config.url,
    publishableKey: config.publishableKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      detectSessionInUri: true,
    ),
  );
  runApp(const TheDayBusinessApp());
}

class SupabaseTestConfigRequired extends StatelessWidget {
  const SupabaseTestConfigRequired({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Configuration de test requise',
      home: Scaffold(
        appBar: AppBar(title: const Text('Configuration de test requise')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              '$message\n\n'
              'Renseignez TDB_SUPABASE_TEST_URL et '
              'TDB_SUPABASE_TEST_PUBLISHABLE_KEY avec un projet de test '
              'distinct. N’utilisez jamais une clé service_role.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class TheDayBusinessApp extends StatelessWidget {
  const TheDayBusinessApp({super.key});

  @override
  Widget build(BuildContext context) {
    const brandRed = Color(0xffb3262d);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'THE DAY BUSINESS RDC',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme:
            ColorScheme.fromSeed(seedColor: brandRed, primary: brandRed),
        scaffoldBackgroundColor: const Color(0xfff8f6f2),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0.5,
          margin: EdgeInsets.zero,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color(0xffe7e1d8)),
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class Property {
  const Property({
    required this.id,
    required this.reference,
    required this.title,
    required this.price,
    required this.description,
    required this.location,
    required this.type,
    required this.icon,
    required this.imageAsset,
    this.isNew = false,
    this.isLocal = false,
    this.availabilityStatus = 'available',
    this.transactionType = 'sale',
    this.currency = 'USD',
    this.priceAmount,
    this.bedrooms,
    this.areaSqm,
    this.dimensions = '',
    this.amenities = const <String>[],
    this.isVerified = false,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.imageUrls = const <String>[],
    this.videoUrls = const <String>[],
  });

  final String id;
  final String reference;
  final String title;
  final String price;
  final String description;
  final String location;
  final String type;
  final IconData icon;
  final String imageAsset;
  final bool isNew;
  final bool isLocal;
  final String availabilityStatus;
  final String transactionType;
  final String currency;
  final double? priceAmount;
  final int? bedrooms;
  final double? areaSqm;
  final String dimensions;
  final List<String> amenities;
  final bool isVerified;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final List<String> imageUrls;
  final List<String> videoUrls;

  Map<String, dynamic> toMap() => {
        'id': id,
        'reference': reference,
        'title': title,
        'price': price,
        'description': description,
        'location': location,
        'type': type,
        'imageAsset': imageAsset,
        'imageUrl': imageUrl,
        'image_urls': imageUrls,
        'video_urls': videoUrls,
        'availability_status': availabilityStatus,
        'transaction_type': transactionType,
        'currency': currency,
        'price_amount': priceAmount,
        'bedrooms': bedrooms,
        'area_sqm': areaSqm,
        'dimensions': dimensions,
        'amenities': amenities,
        'is_verified': isVerified,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory Property.fromMap(Map<String, dynamic> map) {
    final type =
        map['property_type'] as String? ?? map['type'] as String? ?? 'Autre';
    final legacyImageUrl =
        map['image_url'] as String? ?? map['imageUrl'] as String?;
    final imageUrls = <String>[];
    final rawImageUrls = map['image_urls'] ?? map['imageUrls'];
    if (rawImageUrls is List) {
      imageUrls.addAll(rawImageUrls.whereType<String>());
    }
    if (legacyImageUrl != null &&
        legacyImageUrl.trim().isNotEmpty &&
        !imageUrls.contains(legacyImageUrl)) {
      imageUrls.insert(0, legacyImageUrl);
    }
    final rawVideoUrls = map['video_urls'] ?? map['videoUrls'];
    final videoUrls = rawVideoUrls is List
        ? rawVideoUrls.whereType<String>().toList()
        : <String>[];
    return Property(
      id: map['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      reference: map['reference'] as String? ?? 'TDB-LOCAL',
      title: map['title'] as String? ?? 'Bien immobilier',
      price: map['price'] as String? ?? 'Prix à confirmer',
      description: map['description'] as String? ?? '',
      location: map['location'] as String? ?? 'Kinshasa, RDC',
      type: type,
      icon: _iconForType(type),
      imageAsset: map['imageAsset'] as String? ?? _imageForType(type),
      transactionType: map['transaction_type'] as String? ?? 'sale',
      currency: map['currency'] as String? ?? 'USD',
      priceAmount: (map['price_amount'] as num?)?.toDouble(),
      bedrooms: (map['bedrooms'] as num?)?.toInt(),
      areaSqm: (map['area_sqm'] as num?)?.toDouble(),
      dimensions: map['dimensions'] as String? ?? '',
      amenities: (map['amenities'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      isVerified: map['is_verified'] as bool? ?? false,
      imageUrl: legacyImageUrl,
      imageUrls: imageUrls,
      videoUrls: videoUrls,
      isNew: map['isNew'] as bool? ?? false,
      isLocal: map['isLocal'] as bool? ?? false,
      availabilityStatus: map['availability_status'] as String? ?? 'available',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}

IconData _iconForType(String type) {
  switch (type) {
    case 'Villa':
      return Icons.villa;
    case 'Parcelle':
      return Icons.landscape;
    case 'Bureau':
      return Icons.business;
    case 'Commerce':
      return Icons.storefront;
    default:
      return Icons.apartment;
  }
}

String _imageForType(String type) {
  switch (type) {
    case 'Villa':
      return 'assets/property_ma_campagne.jpg';
    case 'Parcelle':
      return 'assets/property_gb.jpg';
    case 'Appartement':
      return 'assets/property_ngaliema.jpg';
    default:
      return 'assets/property_mont_ngafula.jpg';
  }
}

const seedProperties = <Property>[
  Property(
      id: 'ngaliema-mimosa',
      reference: 'TDB-001',
      title: 'Appartement — Ngaliema Mimosa',
      price: '700 USD / mois',
      description: '3 chambres • double salon • 3 salles de bain',
      location: 'Ngaliema, Kinshasa',
      type: 'Appartement',
      icon: Icons.apartment,
      imageAsset: 'assets/property_ngaliema.jpg',
      isNew: true),
  Property(
      id: 'ma-campagne',
      reference: 'TDB-002',
      title: 'Villa — Ma Campagne',
      price: '2 700 USD / mois',
      description: '5 chambres • 3 salons • 4 salles de bain',
      location: 'Ma Campagne, Kinshasa',
      type: 'Villa',
      icon: Icons.villa,
      imageAsset: 'assets/property_ma_campagne.jpg'),
  Property(
      id: 'gb-maman-sofa',
      reference: 'TDB-003',
      title: 'Parcelle — GB Maman Sofa',
      price: '65 000 USD',
      description: 'Morcellement • 6 m × 18 m',
      location: 'GB, Kinshasa',
      type: 'Parcelle',
      icon: Icons.landscape,
      imageAsset: 'assets/property_gb.jpg'),
  Property(
      id: 'mont-ngafula',
      reference: 'TDB-004',
      title: 'Appartement — Mont-Ngafula',
      price: '350 USD / mois',
      description: '2 chambres • grand salon • cuisine • salle de bain',
      location: 'Mont-Ngafula, Kinshasa',
      type: 'Appartement',
      icon: Icons.apartment,
      imageAsset: 'assets/property_mont_ngafula.jpg'),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _favoritesKey = 'property_favorites';
  static const _localPropertiesKey = 'local_properties';
  static const _mediaChannel = MethodChannel('thedaybusinessrdc/media');

  final searchController = TextEditingController();
  final filters = const [
    'Tous',
    'Appartement',
    'Villa',
    'Parcelle',
    'Bureau',
    'Commerce'
  ];
  final availabilityFilters = const [
    'Tous',
    'Disponible',
    'Réservé',
    'Vendu',
    'Loué',
  ];
  String selectedFilter = 'Tous';
  String selectedAvailability = 'Tous';
  String selectedTransaction = 'Tous';
  String search = '';
  Set<String> favorites = <String>{};
  Set<String> expandedDescriptions = <String>{};
  List<Property> localProperties = <Property>[];
  List<Property> remoteProperties = <Property>[];
  StreamSubscription<List<Map<String, dynamic>>>? _propertySubscription;
  bool favoritesOnly = false;
  bool isLoading = true;

  List<Property> get allProperties {
    final seenReferences = <String>{};
    return [...remoteProperties, ...localProperties, ...seedProperties]
        .where((property) => seenReferences.add(property.reference))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadLocalData();
    _watchPublishedProperties();
  }

  @override
  void dispose() {
    searchController.dispose();
    _propertySubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedProperties =
        prefs.getStringList(_localPropertiesKey) ?? <String>[];
    final savedFavorites = prefs.getStringList(_favoritesKey) ?? <String>[];
    var fetchedProperties = <Property>[];
    var remoteFetchSucceeded = false;
    try {
      final rows = await supabase
          .from('properties')
          .select()
          .eq('status', 'published')
          .order('published_at', ascending: false);
      fetchedProperties = (rows as List)
          .map((row) => Property.fromMap(Map<String, dynamic>.from(row as Map)))
          .toList();
      remoteFetchSucceeded = true;
    } catch (_) {
      // Keep cached/local and demonstration listings available while offline.
    }
    if (!mounted) return;
    setState(() {
      localProperties = savedProperties
          .map((item) =>
              Property.fromMap(jsonDecode(item) as Map<String, dynamic>))
          .toList();
      if (remoteFetchSucceeded) remoteProperties = fetchedProperties;
      favorites = savedFavorites.toSet();
      isLoading = false;
    });
  }

  void _watchPublishedProperties() {
    _propertySubscription = supabase
        .from('properties')
        .stream(primaryKey: ['id'])
        .eq('status', 'published')
        .listen((rows) {
          if (!mounted) return;
          setState(
              () => remoteProperties = rows.map(Property.fromMap).toList());
        }, onError: (_) {
          // A failed realtime connection does not prevent manual refresh or public browsing.
        });
  }

  Future<void> _saveLocalProperties() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_localPropertiesKey,
        localProperties.map((item) => jsonEncode(item.toMap())).toList());
  }

  Future<void> _toggleFavorite(Property property) async {
    final updated = {...favorites};
    if (!updated.add(property.id)) updated.remove(property.id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, updated.toList());
    if (mounted) setState(() => favorites = updated);
  }

  List<Property> get visibleProperties {
    final query = search.trim().toLowerCase();
    return allProperties.where((property) {
      final matchesFilter =
          selectedFilter == 'Tous' || property.type == selectedFilter;
      final matchesTransaction = selectedTransaction == 'Tous' ||
          (selectedTransaction == 'Vente' &&
              property.transactionType == 'sale') ||
          (selectedTransaction == 'Location' &&
              property.transactionType == 'rent');
      final searchable =
          '${property.title} ${property.location} ${property.type} ${property.description} ${property.dimensions} ${property.amenities.join(' ')} ${property.transactionType} ${property.currency} ${property.priceAmount ?? ''} ${property.bedrooms ?? ''} ${property.areaSqm ?? ''}'
              .toLowerCase();
      final matchesSearch = query.isEmpty || searchable.contains(query);
      final matchesFavorites =
          !favoritesOnly || favorites.contains(property.id);
      final availability = switch (property.availabilityStatus) {
        'reserved' => 'Réservé',
        'sold' => 'Vendu',
        'rented' => 'Loué',
        _ => 'Disponible',
      };
      final matchesAvailability = selectedAvailability == 'Tous' ||
          availability == selectedAvailability;
      return matchesFilter &&
          matchesTransaction &&
          matchesSearch &&
          matchesFavorites &&
          matchesAvailability;
    }).toList();
  }

  Future<void> _openWhatsApp([Property? property]) async {
    final subject = property == null
        ? 'Bonjour THE DAY BUSINESS RDC, je souhaite avoir des informations.'
        : 'Bonjour THE DAY BUSINESS RDC, je suis intéressé par : ${property.title} (${property.location}).';
    final uri = Uri.parse(
        'https://wa.me/243996822203?text=${Uri.encodeComponent(subject)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callNumber(String number) async =>
      launchUrl(Uri.parse('tel:$number'), mode: LaunchMode.externalApplication);

  Future<void> _openMap(Property property) async {
    final query = property.latitude != null && property.longitude != null
        ? '${property.latitude},${property.longitude}'
        : property.location;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<Uint8List?> _downloadShareImage(String url) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) return null;
      final bytes = await response
          .fold<List<int>>(<int>[], (buffer, chunk) => buffer..addAll(chunk));
      return Uint8List.fromList(bytes);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _shareProperty(Property property) async {
    final message =
        '${property.title}\n${property.price}\n${property.location}\n${property.description}\nRéf. ${property.reference}\nContact : WhatsApp +243 996 822 203 — THE DAY BUSINESS RDC';
    final imageUrls = <String>{
      ...property.imageUrls.where((url) => url.isNotEmpty),
      if (property.imageUrl != null && property.imageUrl!.isNotEmpty)
        property.imageUrl!,
    };
    final images = <Uint8List>[];
    for (final imageUrl in imageUrls) {
      final bytes = await _downloadShareImage(imageUrl);
      if (bytes == null || bytes.isEmpty) continue;
      images.add(bytes);
    }
    if (images.isNotEmpty) {
      final collage = await _makeShareCollage(images, property);
      final file = XFile.fromData(collage ?? images.first,
          name: 'the-day-${property.reference}-photos.png',
          mimeType: 'image/png');
      await Share.shareXFiles([file], text: message, subject: property.title);
      return;
    }
    await Share.share(message, subject: property.title);
  }

  String _videoExtension(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    if (path.endsWith('.mov')) return 'mov';
    if (path.endsWith('.webm')) return 'webm';
    if (path.endsWith('.3gp')) return '3gp';
    return 'mp4';
  }

  String _videoMimeType(String extension) {
    switch (extension) {
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      case '3gp':
        return 'video/3gpp';
      default:
        return 'video/mp4';
    }
  }

  Future<void> _prepareVideoForFacebook(Property property) async {
    final videoUrls =
        property.videoUrls.where((url) => url.startsWith('https://')).toList();
    if (videoUrls.isEmpty) return;
    final videoUrl = videoUrls.first;
    final bytes = await _downloadShareImage(videoUrl);
    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Impossible de télécharger cette vidéo.')));
      }
      return;
    }
    final extension = _videoExtension(videoUrl);
    final message =
        '${property.title}\n${property.price}\n${property.location}\n${property.description}\nRéf. ${property.reference}\nContact : WhatsApp +243 996 822 203 — THE DAY BUSINESS RDC';
    final temporaryFile = File(
        '${Directory.systemTemp.path}/the-day-${property.reference}-facebook.$extension');
    try {
      await temporaryFile.writeAsBytes(bytes, flush: true);
      final saved =
          await _mediaChannel.invokeMethod<bool>('saveVideoToGallery', {
        'path': temporaryFile.path,
        'displayName': 'THE_DAY_${property.reference}.$extension',
        'mimeType': _videoMimeType(extension),
      });
      await Clipboard.setData(ClipboardData(text: message));
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Vidéo prête pour Facebook'),
          content: Text(saved == true
              ? 'La vidéo a été enregistrée dans la galerie, dossier « THE DAY BUSINESS RDC ». Les détails de l’annonce sont copiés. Ouvrez Facebook, créez une publication puis sélectionnez la vidéo et collez le texte.'
              : 'Les détails de l’annonce sont copiés. Enregistrez d’abord la vidéo dans la galerie, puis ouvrez Facebook pour la sélectionner.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final opened = await launchUrl(Uri.parse('fb://feed'),
                    mode: LaunchMode.externalApplication);
                if (!opened) {
                  await launchUrl(Uri.parse('https://www.facebook.com/'),
                      mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.facebook),
              label: const Text('Ouvrir Facebook'),
            ),
          ],
        ),
      );
    } finally {
      if (await temporaryFile.exists()) await temporaryFile.delete();
    }
  }

  List<Rect> _sharePhotoLayout(int count, double width, double height) {
    // Composition photo-only : aucun espace, panneau, texte ou logo ajouté.
    const gap = 0.0;
    if (count <= 1) return [Rect.fromLTWH(0, 0, width, height)];
    if (count == 2) {
      final heroWidth = width * .66;
      return [
        Rect.fromLTWH(0, 0, heroWidth - gap / 2, height),
        Rect.fromLTWH(
            heroWidth + gap / 2, 0, width - heroWidth - gap / 2, height),
      ];
    }
    if (count <= 4) {
      final heroWidth = width * .66;
      final sideWidth = width - heroWidth;
      final sideHeight = (height - gap * (count - 2)) / (count - 1);
      return [
        Rect.fromLTWH(0, 0, heroWidth - gap / 2, height),
        for (var i = 0; i < count - 1; i++)
          Rect.fromLTWH(heroWidth + gap / 2, i * (sideHeight + gap),
              sideWidth - gap / 2, sideHeight),
      ];
    }
    if (count == 5) {
      final heroWidth = width * .60;
      final sideWidth = width - heroWidth;
      final cellWidth = (sideWidth - gap * 1.5) / 2;
      final cellHeight = (height - gap * 1.5) / 2;
      return [
        Rect.fromLTWH(0, 0, heroWidth - gap / 2, height),
        for (var i = 0; i < 4; i++)
          Rect.fromLTWH(heroWidth + gap / 2 + (i % 2) * (cellWidth + gap),
              (i ~/ 2) * (cellHeight + gap), cellWidth, cellHeight),
      ];
    }
    final heroWidth = width * .56;
    final sideWidth = width - heroWidth;
    final rowHeight = (height - gap * 2) / 3;
    final columnWidth = (sideWidth - gap) / 2;
    return [
      Rect.fromLTWH(0, 0, heroWidth - gap / 2, height),
      Rect.fromLTWH(heroWidth + gap / 2, 0, columnWidth, rowHeight),
      Rect.fromLTWH(heroWidth + gap / 2 + columnWidth + gap, 0,
          columnWidth - gap / 2, rowHeight),
      Rect.fromLTWH(
          heroWidth + gap / 2, rowHeight + gap, columnWidth, rowHeight),
      Rect.fromLTWH(heroWidth + gap / 2 + columnWidth + gap, rowHeight + gap,
          columnWidth - gap / 2, rowHeight),
      Rect.fromLTWH(heroWidth + gap / 2, (rowHeight + gap) * 2,
          sideWidth - gap / 2, rowHeight),
    ];
  }

  Future<Uint8List?> _makeShareCollage(
      List<Uint8List> sources, Property property) async {
    final codecs = <ui.Codec>[];
    ui.Codec? logoCodec;
    try {
      final images = <ui.Image>[];
      for (final source in sources.take(6)) {
        final codec = await ui.instantiateImageCodec(source, targetWidth: 1080);
        codecs.add(codec);
        images.add((await codec.getNextFrame()).image);
      }
      final logoBytes = (await rootBundle.load('assets/logo_official_hd.png'))
          .buffer
          .asUint8List();
      logoCodec = await ui.instantiateImageCodec(logoBytes, targetWidth: 320);
      final logo = (await logoCodec.getNextFrame()).image;
      const width = 1080.0;
      const height = 1350.0;
      const photoHeight = 900.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.black, BlendMode.srcOver);
      final tiles = _sharePhotoLayout(images.length, width, photoHeight);
      for (var i = 0; i < images.length; i++) {
        final image = images[i];
        final tile = tiles[i];
        final scale =
            math.max(tile.width / image.width, tile.height / image.height);
        final sourceWidth = tile.width / scale;
        final sourceHeight = tile.height / scale;
        final sourceRect = Rect.fromLTWH((image.width - sourceWidth) / 2,
            (image.height - sourceHeight) / 2, sourceWidth, sourceHeight);
        final roundedTile =
            RRect.fromRectAndRadius(tile, const Radius.circular(10));
        canvas.save();
        canvas.clipRRect(roundedTile);
        canvas.drawImageRect(image, sourceRect, tile,
            Paint()..filterQuality = FilterQuality.high);
        canvas.restore();
      }
      canvas.drawRect(
          const Rect.fromLTWH(0, photoHeight, width, height - photoHeight),
          Paint()..color = Colors.black);
      _drawShareText(canvas, 'THE DAY BUSINESS RDC', const Offset(58, 942), 26,
          const Color(0xffffd07a), FontWeight.w700, 680, 1);
      _drawShareText(canvas, property.title, const Offset(58, 980), 48,
          Colors.white, FontWeight.w800, 700, 1);
      _drawShareText(canvas, property.price, const Offset(58, 1055), 32,
          const Color(0xffffd07a), FontWeight.w800, 690, 1);
      _drawShareText(canvas, property.location, const Offset(58, 1105), 26,
          Colors.white, FontWeight.w700, 690, 1);
      final dimensions = property.dimensions.trim().isNotEmpty
          ? property.dimensions.trim()
          : property.areaSqm != null
              ? '${property.areaSqm!.toStringAsFixed(0)} m²'
              : '';
      if (dimensions.isNotEmpty) {
        _drawShareText(canvas, dimensions, const Offset(58, 1150), 23,
            Colors.white, FontWeight.w700, 690, 1);
      }
      _drawShareText(canvas, 'Réf. ${property.reference}', const Offset(58, 1190),
          20, const Color(0xffd8c9bd), FontWeight.w700, 690, 1);
      _drawShareText(canvas, '+243 829 325 793  ·  +243 996 822 203',
          const Offset(58, 1230), 18, Colors.white, FontWeight.w500, 690, 1);
      _drawShareText(canvas, 'Vous servir est notre priorité', const Offset(58, 1280),
          18, const Color(0xffd9d0c9), FontWeight.w400, 690, 1);
      final logoRect = Rect.fromLTWH(790, 950, 240, 235);
      canvas.drawImageRect(
          logo,
          Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
          logoRect,
          Paint()..filterQuality = FilterQuality.high);
      final picture = recorder.endRecording();
      final output = await picture.toImage(width.toInt(), height.toInt());
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    } finally {
      for (final codec in codecs) {
        codec.dispose();
      }
      logoCodec?.dispose();
    }
  }

  void _drawShareText(Canvas canvas, String text, Offset offset, double size,
      Color color, FontWeight weight, double maxWidth, int maxLines) {
    final painter = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              color: color, fontSize: size, fontWeight: weight, height: 1.05)),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  Future<void> _showVisitRequestForm(Property property) async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final messageController = TextEditingController();
    var consent = false;

    final draft = await showDialog<VisitRequestDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Demander une visite'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(property.location,
                    style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Votre nom *',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone *',
                    hintText: '+243 …',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Message (facultatif)',
                    hintText: 'Créneau souhaité, questions…',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  onChanged: (value) =>
                      setDialogState(() => consent = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'J’accepte d’être contacté au sujet de cette demande.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    phoneController.text.trim().isEmpty ||
                    !consent) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text(
                        'Indiquez votre nom, votre téléphone et votre consentement.'),
                  ));
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  VisitRequestDraft(
                    name: nameController.text.trim(),
                    phone: phoneController.text.trim(),
                    message: messageController.text.trim(),
                    consent: consent,
                  ),
                );
              },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    phoneController.dispose();
    messageController.dispose();
    if (draft == null || !mounted) return;

    try {
      await VisitRequestService(supabase).submit(
        draft: draft,
        propertyReference: property.reference,
        propertyTitle: property.title,
        propertyLocation: property.location,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Demande envoyée. Notre équipe va vous contacter.'),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'La demande en ligne est indisponible. WhatsApp va s’ouvrir pour vous aider.'),
      ));
      await _openWhatsApp(property);
    }
  }

  Future<void> _reportProperty(Property property) async {
    final detailsController = TextEditingController();
    var reason = 'incorrect_information';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Signaler cette annonce'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: reason,
              decoration: const InputDecoration(labelText: 'Motif'),
              items: const [
                DropdownMenuItem(
                    value: 'incorrect_information',
                    child: Text('Informations incorrectes')),
                DropdownMenuItem(
                    value: 'unavailable', child: Text('Bien indisponible')),
                DropdownMenuItem(
                    value: 'suspected_fraud',
                    child: Text('Suspicion de fraude')),
                DropdownMenuItem(
                    value: 'inappropriate_content',
                    child: Text('Contenu inapproprié')),
                DropdownMenuItem(value: 'other', child: Text('Autre')),
              ],
              onChanged: (value) {
                if (value != null) setDialogState(() => reason = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsController,
              maxLength: 2000,
              maxLines: 4,
              decoration:
                  const InputDecoration(labelText: 'Détails (facultatif)'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Annuler')),
            FilledButton(
                onPressed: () => Navigator.pop(dialogContext, {
                      'reason': reason,
                      'details': detailsController.text.trim(),
                    }),
                child: const Text('Envoyer')),
          ],
        ),
      ),
    );
    detailsController.dispose();
    if (result == null || !mounted) return;
    try {
      await supabase.from('property_reports').insert({
        'property_reference': property.reference,
        'reason': result['reason'],
        'details': result['details'],
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Signalement envoyé à l’équipe pour vérification.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Signalement indisponible pour le moment. Réessayez plus tard.'),
        ));
      }
    }
  }

  void _showProperty(Property property) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _propertyGallery(property, height: 220)),
              const SizedBox(height: 14),
              Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(property.reference,
                        style: TextStyle(
                            color: Theme.of(sheetContext).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1)),
                    if (property.isVerified)
                      const Chip(
                        avatar: Icon(Icons.verified, size: 17),
                        label: Text('Vérifié par l’équipe'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ]),
              const SizedBox(height: 8),
              Row(children: [
                CircleAvatar(
                    radius: 28,
                    backgroundColor:
                        Theme.of(sheetContext).colorScheme.primaryContainer,
                    child: Icon(property.icon,
                        color: Theme.of(sheetContext).colorScheme.primary)),
                const SizedBox(width: 14),
                Expanded(
                    child: Text(property.title,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 20),
              Text(property.price,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(sheetContext).colorScheme.primary)),
              const SizedBox(height: 8),
              Text(property.location,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              if (property.priceAmount != null ||
                  property.bedrooms != null ||
                  property.areaSqm != null ||
                  property.amenities.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  Chip(
                      label: Text(property.transactionType == 'rent'
                          ? 'Location'
                          : 'Vente')),
                  if (property.bedrooms != null)
                    Chip(label: Text('${property.bedrooms} chambre(s)')),
                  if (property.areaSqm != null)
                    Chip(label: Text('${property.areaSqm} m²')),
                  if (property.priceAmount != null)
                    Chip(
                        label: Text(
                            '${property.priceAmount} ${property.currency}')),
                ]),
                if (property.amenities.isNotEmpty)
                  Text('Équipements : ${property.amenities.join(', ')}'),
                if (property.dimensions.isNotEmpty)
                  Text('Dimensions : ${property.dimensions}'),
              ],
              const SizedBox(height: 6),
              Text(_availabilityLabel(property.availabilityStatus),
                  style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.primary,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(property.description),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(
                    child: FilledButton.icon(
                        onPressed: () => _showVisitRequestForm(property),
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Demander une visite'))),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                    tooltip: 'Partager ce bien',
                    onPressed: () => _shareProperty(property),
                    icon: const Icon(Icons.share)),
                if (property.videoUrls.isNotEmpty)
                  IconButton.filledTonal(
                      tooltip: 'Préparer la vidéo pour Facebook',
                      onPressed: () => _prepareVideoForFacebook(property),
                      icon: const Icon(Icons.video_library_outlined)),
                IconButton.filledTonal(
                    tooltip: 'Voir sur Google Maps',
                    onPressed: () => _openMap(property),
                    icon: const Icon(Icons.map_outlined))
              ]),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _reportProperty(property),
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Signaler cette annonce'),
                ),
              ),
            ]),
      ),
    );
  }

  String _availabilityLabel(String status) {
    switch (status) {
      case 'reserved':
        return 'Réservé';
      case 'sold':
        return 'Vendu';
      case 'rented':
        return 'Loué';
      default:
        return 'Disponible';
    }
  }

  Future<void> _showPublishForm() async {
    final titleController = TextEditingController();
    final locationController = TextEditingController();
    final priceController = TextEditingController();
    final descriptionController = TextEditingController();
    String type = 'Appartement';

    final property = await showDialog<Property>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
                title: const Text('Publier un bien'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text(
                      'Le bien sera enregistré sur cet appareil et transmis à notre équipe pour validation.',
                      style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 14),
                  TextField(
                      controller: titleController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Nom du bien *',
                          prefixIcon: Icon(Icons.home_work))),
                  const SizedBox(height: 10),
                  TextField(
                      controller: locationController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Commune / quartier *',
                          prefixIcon: Icon(Icons.location_on))),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(
                          labelText: 'Type de bien',
                          prefixIcon: Icon(Icons.category_outlined)),
                      items: filters
                          .where((item) => item != 'Tous')
                          .map((item) =>
                              DropdownMenuItem(value: item, child: Text(item)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setDialogState(() => type = value);
                      }),
                  const SizedBox(height: 10),
                  TextField(
                      controller: priceController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Prix indicatif *',
                          prefixIcon: Icon(Icons.attach_money))),
                  const SizedBox(height: 10),
                  TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                          labelText: 'Description',
                          prefixIcon: Icon(Icons.notes_outlined))),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Annuler')),
                  FilledButton(
                      onPressed: () {
                        if (titleController.text.trim().isEmpty ||
                            locationController.text.trim().isEmpty ||
                            priceController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text(
                                  'Veuillez remplir les champs obligatoires.')));
                          return;
                        }
                        final stamp = DateTime.now().millisecondsSinceEpoch;
                        Navigator.pop(
                            dialogContext,
                            Property(
                                id: 'local-$stamp',
                                reference:
                                    'TDB-${stamp.toString().substring(stamp.toString().length - 4)}',
                                title: titleController.text.trim(),
                                price: priceController.text.trim(),
                                description:
                                    descriptionController.text.trim().isEmpty
                                        ? 'Détails à confirmer avec l’équipe'
                                        : descriptionController.text.trim(),
                                location:
                                    '${locationController.text.trim()}, Kinshasa',
                                type: type,
                                icon: _iconForType(type),
                                imageAsset: _imageForType(type),
                                isNew: true,
                                isLocal: true));
                      },
                      child: const Text('Enregistrer')),
                ],
              )),
    );

    titleController.dispose();
    locationController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    if (property == null || !mounted) return;
    setState(() => localProperties = [property, ...localProperties]);
    await _saveLocalProperties();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bien enregistré. Notre équipe va vous contacter.')));
    await _openWhatsApp(property);
  }

  void _resetFilters() {
    searchController.clear();
    setState(() {
      search = '';
      selectedFilter = 'Tous';
      selectedAvailability = 'Tous';
      selectedTransaction = 'Tous';
      favoritesOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('THE DAY BUSINESS RDC',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .2)),
        centerTitle: true,
        actions: [
          IconButton(
              tooltip: 'Favoris',
              onPressed: () => setState(() => favoritesOnly = !favoritesOnly),
              icon: Icon(favoritesOnly ? Icons.favorite : Icons.favorite_border,
                  color: favoritesOnly ? primary : null))
        ],
      ),
      drawer: Drawer(
          child: SafeArea(
              child: ListView(padding: EdgeInsets.zero, children: [
        DrawerHeader(
            decoration: BoxDecoration(color: primary),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Image.asset('assets/logo.png', fit: BoxFit.contain)),
              const Text('L’immobilier autrement',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600))
            ])),
        ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Accueil'),
            selected: !favoritesOnly,
            onTap: () {
              setState(() => favoritesOnly = false);
              Navigator.pop(context);
            }),
        ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Mes favoris'),
            trailing: favorites.isEmpty ? null : Text('${favorites.length}'),
            onTap: () {
              setState(() => favoritesOnly = true);
              Navigator.pop(context);
            }),
        ListTile(
            leading: const Icon(Icons.add_business_outlined),
            title: const Text('Publier un bien'),
            onTap: () {
              Navigator.pop(context);
              _showPublishForm();
            }),
        ListTile(
            leading: const Icon(Icons.domain_add_outlined),
            title: const Text('Gérer les annonces'),
            subtitle: const Text('Publication immobilière sécurisée'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminPropertiesPage()));
            }),
        const Divider(),
        const ListTile(
            leading: Icon(Icons.email_outlined),
            title: Text('immotheday@gmail.com'),
            dense: true),
        ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: const Text('+243 829 325 793'),
            dense: true,
            onTap: () => _callNumber('+243829325793')),
      ]))),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _showPublishForm,
          icon: const Icon(Icons.add),
          label: const Text('Publier')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLocalData,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(22)),
                        child: Row(children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                const Text(
                                    'Votre prochain chez-vous commence ici.',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                Text(
                                    'Achetez, louez et investissez en toute confiance.',
                                    style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: .88)))
                              ])),
                          const SizedBox(width: 8),
                          ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset('assets/logo.png',
                                  width: 82, height: 82, fit: BoxFit.cover)),
                        ])),
                    const SizedBox(height: 8),
                    Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                            color: primary.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          Icon(Icons.favorite_outline,
                              size: 17, color: primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: MarqueeSlogan(
                              text: 'Vous servir est notre priorité.',
                              color: primary,
                            ),
                          ),
                        ])),
                    const SizedBox(height: 16),
                    TextField(
                        controller: searchController,
                        onChanged: (value) => setState(() => search = value),
                        decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            hintText: 'Rechercher une commune, un quartier...',
                            suffixIcon: search.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: _resetFilters,
                                    icon: const Icon(Icons.clear)))),
                    const SizedBox(height: 14),
                    SizedBox(
                        height: 42,
                        child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: filters.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, index) {
                              final filter = filters[index];
                              return ChoiceChip(
                                  label: Text(filter),
                                  selected: selectedFilter == filter,
                                  onSelected: (_) =>
                                      setState(() => selectedFilter = filter));
                            })),
                    const SizedBox(height: 10),
                    SizedBox(
                        height: 42,
                        child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount:
                                const ['Tous', 'Vente', 'Location'].length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, index) {
                              const transactions = [
                                'Tous',
                                'Vente',
                                'Location'
                              ];
                              final item = transactions[index];
                              return ChoiceChip(
                                label: Text(item),
                                selected: selectedTransaction == item,
                                onSelected: (_) =>
                                    setState(() => selectedTransaction = item),
                              );
                            })),
                    const SizedBox(height: 22),
                    SizedBox(
                        height: 42,
                        child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: availabilityFilters.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, index) {
                              final availability = availabilityFilters[index];
                              return ChoiceChip(
                                  label: Text(availability),
                                  selected:
                                      selectedAvailability == availability,
                                  onSelected: (_) => setState(() =>
                                      selectedAvailability = availability));
                            })),
                    const SizedBox(height: 22),
                    Row(children: [
                      Text(favoritesOnly ? 'Mes favoris' : 'Biens disponibles',
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text('${visibleProperties.length} résultat(s)',
                          style: TextStyle(color: Colors.grey.shade700))
                    ]),
                    const SizedBox(height: 10),
                    if (visibleProperties.isEmpty)
                      _emptyState()
                    else
                      ...visibleProperties.map(_propertyCard),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: FilledButton.icon(
                              onPressed: _openWhatsApp,
                              icon: const Icon(Icons.chat),
                              label: const Text('WhatsApp'))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: OutlinedButton.icon(
                              onPressed: () => _callNumber('+243829325793'),
                              icon: const Icon(Icons.phone),
                              label: const Text('Appeler')))
                    ]),
                    const SizedBox(height: 14),
                    const Text(
                        'Vodacom : +243 829 325 793\nOrange : +243 850 765 454\nWhatsApp : +243 996 822 203',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54, height: 1.5)),
                  ])),
    );
  }

  List<PropertyMediaItem> _propertyMediaItems(Property property) {
    final photoUrls = List<String>.from(property.imageUrls);
    if (property.imageUrl != null &&
        property.imageUrl!.startsWith('https://') &&
        !photoUrls.contains(property.imageUrl)) {
      photoUrls.insert(0, property.imageUrl!);
    }
    return <PropertyMediaItem>[
      ...photoUrls.map((url) => PropertyMediaItem(url: url, isVideo: false)),
      ...property.videoUrls
          .map((url) => PropertyMediaItem(url: url, isVideo: true)),
    ];
  }

  Widget _propertyImage(Property property, {required double height}) {
    final mediaItems = _propertyMediaItems(property);
    final videoUrls =
        property.videoUrls.where((url) => url.startsWith('https://')).toList();
    if (videoUrls.isNotEmpty) {
      final videoIndex = mediaItems
          .indexWhere((item) => item.isVideo && item.url == videoUrls.first);
      void openFullScreen() => showPropertyMediaFullScreen(
            context,
            items: mediaItems,
            title: property.title,
            initialIndex: videoIndex,
          );
      return GestureDetector(
        onTap: openFullScreen,
        child: InlineNetworkVideo(
          key: ValueKey('home-video-${property.reference}'),
          url: videoUrls.first,
          onOpenFullScreen: openFullScreen,
        ),
      );
    }

    final imageUrl = property.imageUrls.isNotEmpty
        ? property.imageUrls.first
        : property.imageUrl;
    if (imageUrl != null && imageUrl.startsWith('https://')) {
      if (mediaItems.isEmpty) {
        mediaItems.add(PropertyMediaItem(url: imageUrl, isVideo: false));
      }
      return GestureDetector(
        onTap: () => showPropertyMediaFullScreen(context,
            items: mediaItems, title: property.title),
        child: ColoredBox(
          color: Colors.black,
          child: Image.network(
            imageUrl,
            width: double.infinity,
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Image.asset(property.imageAsset,
                width: double.infinity, height: height, fit: BoxFit.contain),
          ),
        ),
      );
    }
    return Image.asset(property.imageAsset,
        width: double.infinity, height: height, fit: BoxFit.cover);
  }

  Widget _propertyGallery(Property property, {required double height}) {
    final items = _propertyMediaItems(property);
    return PropertyMediaGallery(
      items: items,
      fallbackAsset: property.imageAsset,
      height: height,
      title: property.title,
    );
  }

  Widget _propertyCard(Property property) {
    final isFavorite = favorites.contains(property.id);
    final mediaItems = _propertyMediaItems(property);
    final firstVideoIndex = mediaItems.indexWhere((item) => item.isVideo);
    final descriptionExpanded = expandedDescriptions.contains(property.id);
    final canExpandDescription = property.description.trim().length > 90;
    return Card(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: () => _showProperty(property),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(children: [
                SizedBox(
                    width: double.infinity,
                    height: 148,
                    child: _propertyImage(property, height: 148)),
                Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .68),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(property.reference,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                letterSpacing: .8)))),
                Positioned(
                    right: 8,
                    top: 8,
                    child: Row(children: [
                      Material(
                          color: Colors.white.withValues(alpha: .92),
                          shape: const CircleBorder(),
                          child: IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Partager',
                              onPressed: () => _shareProperty(property),
                              icon: const Icon(Icons.share))),
                      const SizedBox(width: 5),
                      Material(
                          color: Colors.white.withValues(alpha: .92),
                          shape: const CircleBorder(),
                          child: IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Favori',
                              onPressed: () => _toggleFavorite(property),
                              icon: Icon(
                                  isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFavorite
                                      ? Theme.of(context).colorScheme.primary
                                      : null)))
                    ])),
              ]),
              Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text(property.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16))),
                          if (property.isNew) const _NewBadge()
                        ]),
                        Wrap(spacing: 6, runSpacing: 0, children: [
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(property.transactionType == 'rent'
                                ? 'Location'
                                : 'Vente'),
                          ),
                          if (property.isVerified)
                            const Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(Icons.verified, size: 16),
                              label: Text('Vérifié'),
                            ),
                          if (property.bedrooms != null)
                            Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text('${property.bedrooms} ch.')),
                          if (property.areaSqm != null)
                            Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text('${property.areaSqm} m²')),
                        ]),
                        if (firstVideoIndex >= 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 36),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => showPropertyMediaFullScreen(
                                context,
                                items: mediaItems,
                                title: property.title,
                                initialIndex: firstVideoIndex,
                              ),
                              icon: const Icon(Icons.play_circle_fill),
                              label: const Text('Lire la vidéo'),
                            ),
                          ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: canExpandDescription
                              ? () => setState(() {
                                    if (descriptionExpanded) {
                                      expandedDescriptions.remove(property.id);
                                    } else {
                                      expandedDescriptions.add(property.id);
                                    }
                                  })
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                property.description,
                                maxLines:
                                    canExpandDescription && !descriptionExpanded
                                        ? 2
                                        : null,
                                overflow: descriptionExpanded
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                              if (canExpandDescription)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      minimumSize: const Size(0, 32),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => setState(() {
                                      if (descriptionExpanded) {
                                        expandedDescriptions
                                            .remove(property.id);
                                      } else {
                                        expandedDescriptions.add(property.id);
                                      }
                                    }),
                                    child: Text(descriptionExpanded
                                        ? 'Réduire'
                                        : 'Lire la suite'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 16, color: Colors.grey.shade700),
                            const SizedBox(width: 3),
                            Expanded(
                                child: Text(property.location,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600))),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(property.price,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 13)),
                      ])),
            ])));
  }

  Widget _emptyState() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(children: [
        Icon(Icons.search_off, size: 52, color: Colors.grey.shade400),
        const SizedBox(height: 10),
        const Text('Aucun bien ne correspond à votre recherche.'),
        const SizedBox(height: 6),
        TextButton(
            onPressed: _resetFilters,
            child: const Text('Réinitialiser les filtres'))
      ]));
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.green.shade50, borderRadius: BorderRadius.circular(5)),
      child: Text('NOUVEAU',
          style: TextStyle(
              fontSize: 9,
              color: Colors.green.shade700,
              fontWeight: FontWeight.bold)));
}

class AdminPropertiesPage extends StatefulWidget {
  const AdminPropertiesPage({super.key});

  @override
  State<AdminPropertiesPage> createState() => _AdminPropertiesPageState();
}

class _AdminPropertiesPageState extends State<AdminPropertiesPage> {
  static const _adminEmail = 'immotheday@gmail.com';
  static const _propertyTypes = [
    'Appartement',
    'Villa',
    'Parcelle',
    'Bureau',
    'Commerce',
    'Autre'
  ];

  final _emailController = TextEditingController(text: _adminEmail);
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _bedroomsController = TextEditingController();
  final _areaController = TextEditingController();
  final _dimensionsController = TextEditingController();
  final _amenitiesController = TextEditingController();
  final _socialTitleController = TextEditingController();
  final _socialContentController = TextEditingController();
  static const _mediaBucket = 'property-media';
  static const _maxMediaBytes = 50 * 1024 * 1024;
  static const _maxPhotos = 10;
  static const _maxVideos = 3;

  final _imagePicker = ImagePicker();
  final _imageUrlController = TextEditingController();
  final List<XFile> _selectedPhotos = [];
  final List<XFile> _selectedVideos = [];
  final _socialNetworks = const [
    'Facebook',
    'Instagram',
    'YouTube',
    'TikTok',
    'X / Twitter',
    'Telegram',
    'LinkedIn',
    'Autres applications',
  ];
  final _selectedSocialNetworks = <String>{'Facebook', 'Instagram'};
  StreamSubscription<AuthState>? _authSubscription;
  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _publicationHistory = [];
  List<Map<String, dynamic>> _visitRequests = [];
  List<Map<String, dynamic>> _teamMembers = [];
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _propertyReports = [];
  List<Map<String, dynamic>> _auditLogs = [];
  Map<String, dynamic> _dashboardStats = {};
  Map<String, bool> _teamPermissions = {};
  static const _permissionKeys = <String, String>{
    'can_manage_properties':
        'Créer, modifier, publier des biens et gérer leurs médias',
    'can_delete_properties': 'Supprimer des biens (droit indépendant)',
    'can_verify_properties': 'Vérifier ou retirer la vérification des biens',
    'can_manage_crm': 'Accéder aux demandes et aux données personnelles CRM',
    'can_prepare_social': 'Préparer et partager du contenu social à la demande',
    'can_start_missions': 'Démarrer et gérer ses propres missions terrain',
    'can_view_all_missions': 'Superviser les missions de toute l’équipe',
    'can_review_reports': 'Consulter et traiter les signalements et contacts',
    'can_view_analytics': 'Consulter les statistiques commerciales',
    'can_view_audit': 'Consulter les journaux d’audit',
  };
  int _propertiesOffset = 0;
  bool _hasMoreProperties = true;
  bool _loadingMoreProperties = false;
  String _savedPropertiesSearch = '';
  String _availabilityFilter = 'all';
  String _publicationFilter = 'all';
  String _propertySort = 'recent';
  String? _mediaProgress;
  String _type = 'Appartement';
  String _availabilityStatus = 'available';
  String _transactionType = 'sale';
  String _currency = 'USD';
  bool _checkingAccess = true;
  int _accessCheckVersion = 0;
  bool _isAdmin = false;
  bool _isPrincipalAdmin = false;
  String _teamRole = 'none';
  bool _sendingLink = false;
  bool _saving = false;
  bool _showSocialTools = false;
  bool _showNewProperty = false;
  bool _showMissions = false;
  bool _showCrm = false;
  bool _showReports = false;
  bool _showTeam = false;
  bool _showSavedProperties = false;

  @override
  void initState() {
    super.initState();
    _authSubscription = supabase.auth.onAuthStateChange.listen((_) {
      _checkAccess();
    });
    _checkAccess();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _emailController.dispose();
    _titleController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _bedroomsController.dispose();
    _areaController.dispose();
    _dimensionsController.dispose();
    _amenitiesController.dispose();
    _socialTitleController.dispose();
    _socialContentController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  bool _hasPermission(String key) =>
      _isPrincipalAdmin || _teamPermissions[key] == true;
  bool get _canSeeProperties =>
      _hasPermission('can_manage_properties') ||
      _hasPermission('can_delete_properties') ||
      _hasPermission('can_verify_properties');
  Future<void> _checkAccess() async {
    final checkVersion = ++_accessCheckVersion;
    if (mounted) {
      setState(() {
        _checkingAccess = true;
        _isAdmin = false;
        _isPrincipalAdmin = false;
        _teamRole = 'none';
        _teamPermissions = {};
        _properties = [];
        _visitRequests = [];
        _notifications = [];
        _propertyReports = [];
        _teamMembers = [];
        _publicationHistory = [];
        _auditLogs = [];
        _dashboardStats = {};
      });
    }
    final user = supabase.auth.currentUser;
    final email = user?.email?.trim();
    if (user == null || email == null || email.isEmpty) {
      if (mounted) {
        setState(() {
          _isAdmin = false;
          _isPrincipalAdmin = false;
          _teamRole = 'none';
          _teamPermissions = {};
          _checkingAccess = false;
          _properties = [];
          _visitRequests = [];
          _notifications = [];
          _propertyReports = [];
          _teamMembers = [];
          _publicationHistory = [];
          _auditLogs = [];
          _dashboardStats = {};
        });
      }
      return;
    }
    try {
      final principalRows = await supabase
          .from('app_admins')
          .select('email')
          .ilike('email', email)
          .eq('active', true)
          .limit(1);
      final isPrincipal = principalRows.isNotEmpty;
      var authorized = isPrincipal;
      var role = isPrincipal ? 'principal' : 'none';
      var permissions = <String, bool>{};
      if (isPrincipal) {
        permissions = {for (final key in _permissionKeys.keys) key: true};
      } else {
        final permissionColumns = _permissionKeys.keys.join(',');
        final memberRows = await supabase
            .from('app_team_members')
            .select('role,$permissionColumns')
            .ilike('email', email)
            .eq('active', true)
            .limit(1);
        if (memberRows.isNotEmpty) {
          final row = memberRows.first;
          role = row['role'] as String? ?? 'agent';
          authorized = true;
          permissions = {
            for (final key in _permissionKeys.keys) key: row[key] == true,
          };
        }
      }
      if (!mounted ||
          checkVersion != _accessCheckVersion ||
          supabase.auth.currentUser?.email?.trim().toLowerCase() !=
              email.toLowerCase()) {
        return;
      }
      setState(() {
        _isAdmin = authorized;
        _isPrincipalAdmin = isPrincipal;
        _teamRole = role;
        _teamPermissions = permissions;
        _checkingAccess = false;
      });
      if (!authorized) return;
      if (_canSeeProperties) await _loadProperties();
      if (_hasPermission('can_manage_crm')) {
        await _loadVisitRequests();
        await _loadTeamMembers();
        await _loadNotifications();
      }
      if (_hasPermission('can_review_reports')) await _loadPropertyReports();
      if (_hasPermission('can_prepare_social')) await _loadPublicationHistory();
      if (_hasPermission('can_view_analytics')) await _loadDashboardStats();
      if (_hasPermission('can_view_audit')) await _loadAuditLogs();
    } catch (_) {
      if (!mounted || checkVersion != _accessCheckVersion) return;
      setState(() {
        _isAdmin = false;
        _isPrincipalAdmin = false;
        _teamRole = 'none';
        _teamPermissions = {};
        _checkingAccess = false;
        _properties = [];
        _visitRequests = [];
        _notifications = [];
        _propertyReports = [];
        _teamMembers = [];
        _publicationHistory = [];
        _auditLogs = [];
        _dashboardStats = {};
      });
    }
  }

  Future<void> _sendLoginLink() async {
    final email = _emailController.text.trim().toLowerCase();
    if (!email.contains('@')) {
      _showMessage('Indiquez une adresse e-mail valide.', error: true);
      return;
    }
    setState(() => _sendingLink = true);
    try {
      await supabase.auth.signInWithOtp(
        email: email,
        emailRedirectTo: 'thedaybusinessrdc://auth-callback/',
        shouldCreateUser: false,
      );
      if (mounted) {
        _showMessage(
            'Lien envoyé à $email. Seuls les comptes autorisés par l’Administrateur principal pourront accéder à cet espace.');
      }
    } on AuthException catch (error) {
      if (mounted) {
        _showMessage('Connexion impossible : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
            'Impossible d’envoyer le lien. Vérifie la connexion Internet.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _sendingLink = false);
    }
  }

  Future<void> _signOut() async {
    await supabase.auth.signOut();
    if (mounted) await _checkAccess();
  }

  Future<void> _loadProperties() async {
    if (!_isAdmin || !_canSeeProperties) return;
    try {
      final rows = await supabase
          .from('properties')
          .select()
          .order('created_at', ascending: false)
          .range(0, 19);
      if (mounted) {
        setState(() {
          _properties =
              rows.map((row) => Map<String, dynamic>.from(row)).toList();
          _propertiesOffset = _properties.length;
          _hasMoreProperties = _properties.length == 20;
        });
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de charger les annonces.', error: true);
      }
    }
  }

  Future<void> _loadMoreProperties() async {
    if (!_isAdmin ||
        !_canSeeProperties ||
        _loadingMoreProperties ||
        !_hasMoreProperties) {
      return;
    }
    setState(() => _loadingMoreProperties = true);
    try {
      final rows = await supabase
          .from('properties')
          .select()
          .order('created_at', ascending: false)
          .range(_propertiesOffset, _propertiesOffset + 19);
      if (!mounted) return;
      final next = rows.map((row) => Map<String, dynamic>.from(row)).toList();
      setState(() {
        _properties.addAll(next);
        _propertiesOffset = _properties.length;
        _hasMoreProperties = next.length == 20;
      });
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de charger plus d’annonces.', error: true);
      }
    } finally {
      if (mounted) setState(() => _loadingMoreProperties = false);
    }
  }

  Future<void> _loadVisitRequests() async {
    if (!_isAdmin || !_hasPermission('can_manage_crm')) return;
    try {
      final rows = await supabase
          .from('visit_requests')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      if (mounted) {
        setState(() => _visitRequests =
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de charger les demandes de visite.',
            error: true);
      }
    }
  }

  Future<void> _loadTeamMembers() async {
    if (!_isAdmin ||
        (!_isPrincipalAdmin && !_hasPermission('can_manage_crm'))) {
      return;
    }
    try {
      final List<dynamic> rows;
      if (_isPrincipalAdmin) {
        rows =
            await supabase.from('app_team_members').select().order('full_name');
      } else {
        rows = await supabase.rpc('get_crm_assignee_directory');
      }
      if (mounted) {
        setState(() => _teamMembers =
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
      }
    } catch (_) {
      // Le CRM reste utilisable si la table équipe n’est pas encore migrée.
    }
  }

  Future<void> _loadNotifications() async {
    if (!_isAdmin || !_hasPermission('can_manage_crm')) return;
    try {
      final rows = await supabase
          .from('app_notifications')
          .select()
          .order('created_at', ascending: false)
          .limit(30);
      if (mounted) {
        setState(() => _notifications =
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
      }
    } catch (_) {
      // Les alertes sont optionnelles jusqu’à l’application du schéma SQL.
    }
  }

  Future<void> _markNotificationRead(Map<String, dynamic> notification) async {
    if (!_isAdmin || !_hasPermission('can_manage_crm')) return;
    try {
      await supabase.from('app_notifications').update({
        'read_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', notification['id']);
      await _loadNotifications();
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de marquer l’alerte comme lue.', error: true);
      }
    }
  }

  Future<void> _loadPropertyReports() async {
    if (!_isAdmin || !_hasPermission('can_review_reports')) return;
    try {
      final rows = await supabase
          .from('property_reports')
          .select(
              'id,property_reference,reason,details,status,reporter_contact,created_at,handled_by,resolution_note')
          .order('created_at', ascending: false)
          .limit(50);
      if (mounted) {
        setState(() => _propertyReports =
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
      }
    } catch (_) {
      // La file sera disponible lorsque la migration additive sera appliquée.
    }
  }

  Future<void> _setPropertyReportStatus(
      Map<String, dynamic> report, String status) async {
    if (!_isAdmin || !_hasPermission('can_review_reports')) return;
    try {
      await supabase.from('property_reports').update({
        'status': status,
        'handled_by': supabase.auth.currentUser?.email,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', report['id']);
      await _loadPropertyReports();
      if (mounted) _showMessage('Signalement mis à jour.');
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de traiter ce signalement.', error: true);
      }
    }
  }

  Future<void> _editProperty(Map<String, dynamic> property) async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) return;
    final titleController = TextEditingController(
      text: property['title'] as String? ?? '',
    );
    final descriptionController = TextEditingController(
      text: property['description'] as String? ?? '',
    );
    final priceController = TextEditingController(
      text: property['price'] as String? ?? '',
    );
    final locationController = TextEditingController(
      text: property['location'] as String? ?? '',
    );
    final amountController =
        TextEditingController(text: property['price_amount']?.toString() ?? '');
    final bedroomsController =
        TextEditingController(text: property['bedrooms']?.toString() ?? '');
    final areaController =
        TextEditingController(text: property['area_sqm']?.toString() ?? '');
    final dimensionsController =
        TextEditingController(text: property['dimensions'] as String? ?? '');
    final amenitiesController = TextEditingController(
      text: (property['amenities'] as List<dynamic>? ?? [])
          .whereType<String>()
          .join(', '),
    );

    try {
      final edits = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Corriger le texte de l’annonce'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Titre du bien *',
                      prefixIcon: Icon(Icons.title),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descriptionController,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceController,
                    decoration: const InputDecoration(
                      labelText: 'Prix *',
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: locationController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Commune / quartier *',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Montant numérique')),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: bedroomsController,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Chambres'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: areaController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Surface m²'))),
                  ]),
                  const SizedBox(height: 10),
                  TextField(
                      controller: dimensionsController,
                      decoration:
                          const InputDecoration(labelText: 'Dimensions')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: amenitiesController,
                      decoration: const InputDecoration(
                          labelText: 'Équipements (séparés par virgules)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(
                <String, dynamic>{
                  'title': titleController.text.trim(),
                  'description': descriptionController.text.trim(),
                  'price': priceController.text.trim(),
                  'location': locationController.text.trim(),
                  'price_amount': double.tryParse(
                      amountController.text.trim().replaceAll(',', '.')),
                  'bedrooms': int.tryParse(bedroomsController.text.trim()),
                  'area_sqm': double.tryParse(
                      areaController.text.trim().replaceAll(',', '.')),
                  'dimensions': dimensionsController.text.trim(),
                  'amenities': amenitiesController.text
                      .split(',')
                      .map((item) => item.trim())
                      .where((item) => item.isNotEmpty)
                      .toList(),
                },
              ),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      );

      if (edits == null) return;
      final title = edits['title'] ?? '';
      final price = edits['price'] ?? '';
      final location = edits['location'] ?? '';
      if (title.isEmpty || price.isEmpty || location.isEmpty) {
        _showMessage('Le titre, le prix et le lieu sont obligatoires.',
            error: true);
        return;
      }

      await supabase.from('properties').update({
        'title': title,
        'description': edits['description'] ?? '',
        'price': price,
        'location': location,
        'price_amount': edits['price_amount'],
        'bedrooms': edits['bedrooms'],
        'area_sqm': edits['area_sqm'],
        'dimensions': edits['dimensions'],
        'amenities': edits['amenities'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', property['id']);
      await _loadProperties();
      if (mounted) {
        _showMessage(
            'Corrections enregistrées et visibles dans l’application.');
      }
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Modification refusée : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible d’enregistrer les corrections.', error: true);
      }
    } finally {
      titleController.dispose();
      descriptionController.dispose();
      priceController.dispose();
      locationController.dispose();
      amountController.dispose();
      bedroomsController.dispose();
      areaController.dispose();
      dimensionsController.dispose();
      amenitiesController.dispose();
    }
  }

  Future<void> _pickPhotos({bool useCamera = false}) async {
    if (_selectedPhotos.length >= _maxPhotos) {
      _showMessage('Maximum $_maxPhotos photos par annonce.', error: true);
      return;
    }
    try {
      final files = <XFile>[];
      if (useCamera) {
        final file = await _imagePicker.pickImage(
          source: ImageSource.camera,
        );
        if (file != null) files.add(file);
      } else {
        files.addAll(await _imagePicker.pickMultiImage(
          limit: _maxPhotos - _selectedPhotos.length,
        ));
      }
      for (final file in files) {
        if (_selectedPhotos.length >= _maxPhotos) break;
        if (await _validateMedia(file, isVideo: false)) {
          _selectedPhotos.add(file);
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible d’ouvrir la galerie photo.', error: true);
      }
    }
  }

  Future<void> _pickVideo({bool useCamera = false}) async {
    if (_selectedVideos.length >= _maxVideos) {
      _showMessage('Maximum $_maxVideos vidéos par annonce.', error: true);
      return;
    }
    try {
      final file = await _imagePicker.pickVideo(
        source: useCamera ? ImageSource.camera : ImageSource.gallery,
        maxDuration: const Duration(minutes: 1),
      );
      if (file != null && await _validateMedia(file, isVideo: true)) {
        _selectedVideos.add(file);
        if (mounted) setState(() {});
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible d’ouvrir la galerie vidéo.', error: true);
      }
    }
  }

  String _mimeTypeFor(XFile file, {required bool isVideo}) {
    final reported = file.mimeType?.toLowerCase();
    if (reported != null && reported.contains('/')) return reported;
    final extension =
        file.name.contains('.') ? file.name.split('.').last.toLowerCase() : '';
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' || 'heif' => 'image/heic',
      'mp4' || 'm4v' => 'video/mp4',
      'mov' => 'video/quicktime',
      'webm' => 'video/webm',
      '3gp' => 'video/3gpp',
      _ => isVideo ? 'application/octet-stream' : 'application/octet-stream',
    };
  }

  Future<bool> _validateMedia(XFile file, {required bool isVideo}) async {
    final bytes = await file.length();
    if (bytes > _maxMediaBytes) {
      _showMessage('${file.name} dépasse la limite de 50 Mo.', error: true);
      return false;
    }
    final mime = _mimeTypeFor(file, isVideo: isVideo);
    final accepted = isVideo
        ? const {'video/mp4', 'video/quicktime', 'video/webm', 'video/3gpp'}
        : const {'image/jpeg', 'image/png', 'image/webp', 'image/heic'};
    if (!accepted.contains(mime)) {
      _showMessage('Format non pris en charge : ${file.name}.', error: true);
      return false;
    }
    return true;
  }

  Future<({String path, String url})> _uploadMedia(
    XFile file, {
    required String reference,
    required bool isVideo,
  }) async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) {
      throw StateError('Permission denied: property media');
    }
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final objectPath =
        'properties/$reference/${DateTime.now().microsecondsSinceEpoch}-$safeName';
    final bucket = supabase.storage.from(_mediaBucket);
    // Storage upload returns a key prefixed with the bucket ID; public URLs
    // and remove() both require the path relative to the bucket.
    await bucket.upload(
      objectPath,
      File(file.path),
      fileOptions: FileOptions(
        cacheControl: '3600',
        contentType: _mimeTypeFor(file, isVideo: isVideo),
        upsert: false,
      ),
    );
    return (path: objectPath, url: bucket.getPublicUrl(objectPath));
  }

  Future<void> _cleanupMediaPaths(Iterable<String> paths) async {
    final uniquePaths = paths.toSet();
    if (uniquePaths.isEmpty) return;
    try {
      await supabase.storage.from(_mediaBucket).remove(uniquePaths.toList());
    } catch (_) {
      // A cleanup error should not hide the original upload error.
    }
  }

  Widget _buildMediaPicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Photos et vidéos du bien',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              'Jusqu’à $_maxPhotos photos et $_maxVideos vidéos. Maximum 50 Mo par fichier.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pickPhotos(),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choisir photos'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      _saving ? null : () => _pickPhotos(useCamera: true),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Prendre photo'),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pickVideo(),
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('Choisir vidéo'),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pickVideo(useCamera: true),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Filmer'),
                ),
              ],
            ),
            if (_selectedPhotos.isEmpty && _selectedVideos.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Aucun média sélectionné.',
                    style: TextStyle(color: Colors.black54)),
              ),
            if (_selectedPhotos.isNotEmpty || _selectedVideos.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._selectedPhotos.asMap().entries.map((entry) =>
                      _selectedMediaTile(entry.value,
                          isVideo: false,
                          onRemove: () => setState(
                              () => _selectedPhotos.removeAt(entry.key)))),
                  ..._selectedVideos.asMap().entries.map((entry) =>
                      _selectedMediaTile(entry.value,
                          isVideo: true,
                          onRemove: () => setState(
                              () => _selectedVideos.removeAt(entry.key)))),
                ],
              ),
            ],
            if (_mediaProgress != null) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              Text(_mediaProgress!, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _selectedMediaTile(XFile file,
      {required bool isVideo, required VoidCallback onRemove}) {
    return SizedBox(
      width: 94,
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 94,
                  height: 78,
                  child: isVideo
                      ? const ColoredBox(
                          color: Colors.black87,
                          child: Icon(Icons.play_circle_fill,
                              color: Colors.white, size: 38),
                        )
                      : Image.file(
                          File(file.path),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(
                            color: Colors.black12,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  onPressed: onRemove,
                  tooltip: 'Retirer',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            isVideo ? 'Vidéo • ${file.name}' : file.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  Future<void> _publishProperty() async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) return;
    final price = _priceController.text.trim();
    final location = _locationController.text.trim();
    final title = _titleController.text.trim().isEmpty
        ? '$_type — $location'
        : _titleController.text.trim();
    if (price.isEmpty || location.isEmpty) {
      _showMessage('Remplis le prix et le quartier.', error: true);
      return;
    }
    final manualImageUrl = _imageUrlController.text.trim();
    if (manualImageUrl.isNotEmpty && !manualImageUrl.startsWith('https://')) {
      _showMessage('Le lien photo doit commencer par https://.', error: true);
      return;
    }
    final user = supabase.auth.currentUser;
    if (user == null) {
      _showMessage('Connecte-toi avec le compte administrateur.', error: true);
      return;
    }

    setState(() {
      _saving = true;
      _mediaProgress = null;
    });
    final reference = 'TDB-${DateTime.now().millisecondsSinceEpoch}';
    final photoUrls = <String>[];
    final videoUrls = <String>[];
    final uploadedPaths = <String>[];
    final totalFiles = _selectedPhotos.length + _selectedVideos.length;

    try {
      var completed = 0;
      for (final photo in _selectedPhotos) {
        completed++;
        if (mounted) {
          setState(() =>
              _mediaProgress = 'Envoi de la photo $completed/$totalFiles…');
        }
        final uploaded = await _uploadMedia(
          photo,
          reference: reference,
          isVideo: false,
        );
        photoUrls.add(uploaded.url);
        uploadedPaths.add(uploaded.path);
      }
      for (final video in _selectedVideos) {
        completed++;
        if (mounted) {
          setState(() =>
              _mediaProgress = 'Envoi de la vidéo $completed/$totalFiles…');
        }
        final uploaded = await _uploadMedia(
          video,
          reference: reference,
          isVideo: true,
        );
        videoUrls.add(uploaded.url);
        uploadedPaths.add(uploaded.path);
      }
      if (manualImageUrl.isNotEmpty && !photoUrls.contains(manualImageUrl)) {
        photoUrls.insert(0, manualImageUrl);
      }

      await supabase.from('properties').insert({
        'reference': reference,
        'title': title,
        'price': price,
        'description': _descriptionController.text.trim(),
        'location': location,
        'property_type': _type,
        'image_url': photoUrls.isEmpty ? null : photoUrls.first,
        'image_urls': photoUrls,
        'video_urls': videoUrls,
        'status': 'published',
        'availability_status': _availabilityStatus,
        'transaction_type': _transactionType,
        'currency': _currency,
        'price_amount':
            double.tryParse(_amountController.text.trim().replaceAll(',', '.')),
        'bedrooms': int.tryParse(_bedroomsController.text.trim()),
        'area_sqm':
            double.tryParse(_areaController.text.trim().replaceAll(',', '.')),
        'dimensions': _dimensionsController.text.trim(),
        'amenities': _amenitiesController.text
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
        'is_featured': false,
        'created_by': user.id,
        'published_at': DateTime.now().toUtc().toIso8601String(),
      });
      _titleController.clear();
      _priceController.clear();
      _locationController.clear();
      _descriptionController.clear();
      _amountController.clear();
      _bedroomsController.clear();
      _areaController.clear();
      _dimensionsController.clear();
      _amenitiesController.clear();
      _imageUrlController.clear();
      _selectedPhotos.clear();
      _selectedVideos.clear();
      _availabilityStatus = 'available';
      _transactionType = 'sale';
      _currency = 'USD';
      await _loadProperties();
      if (mounted) {
        _showMessage(
            'Annonce publiée avec ses photos et vidéos pour tous les clients.');
      }
    } catch (error) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await supabase.storage.from(_mediaBucket).remove(uploadedPaths);
        } catch (_) {
          // A cleanup error should not hide the original upload/publication error.
        }
      }
      if (mounted) {
        _showMessage('Publication impossible : $error', error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _mediaProgress = null;
        });
      }
    }
  }

  Future<void> _choosePublicationTarget() async {
    if (!_isAdmin ||
        (!_hasPermission('can_manage_properties') &&
            !_hasPermission('can_prepare_social'))) {
      return;
    }
    if (_titleController.text.trim().isEmpty &&
        _locationController.text.trim().isNotEmpty) {
      _titleController.text = '$_type — ${_locationController.text.trim()}';
    }
    final target = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          const ListTile(
            title: Text('Choisir le type de publication',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          if (_hasPermission('can_manage_properties'))
            ListTile(
              leading: const Icon(Icons.people_alt_outlined),
              title: const Text('1. Publier dans l’application'),
              subtitle: const Text(
                  'Afficher le bien dans l’application et le catalogue.'),
              onTap: () => Navigator.pop(sheetContext, 'clients'),
            ),
          if (_hasPermission('can_prepare_social'))
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('2. Partager'),
              subtitle: const Text(
                  'Le partage final est déclenché manuellement; aucune publication automatique.'),
              onTap: () => Navigator.pop(sheetContext, 'social'),
            ),
        ]),
      ),
    );
    if (target == 'clients' && _hasPermission('can_manage_properties')) {
      await _publishProperty();
    } else if (target == 'social' && _hasPermission('can_prepare_social')) {
      _socialTitleController.text = _titleController.text.trim();
      _socialContentController.text =
          '${_descriptionController.text.trim()}\n\nPrix : ${_priceController.text.trim()}\nLieu : ${_locationController.text.trim()}';
      if (_socialTitleController.text.trim().isEmpty ||
          _socialContentController.text.trim().isEmpty) {
        _showMessage('Complétez le contenu et sélectionnez au moins un réseau.',
            error: true);
        return;
      }
      final shouldShare = await _chooseSocialNetworksForShare();
      if (!shouldShare || _selectedSocialNetworks.isEmpty) return;
      await _prepareSocialPublication();
      final files = <XFile>[..._selectedPhotos, ..._selectedVideos];
      final networkLabel = _selectedSocialNetworks.join(', ');
      final shareText =
          '${_socialContentController.text.trim()}\n\nRéseaux choisis : $networkLabel';
      try {
        if (files.isEmpty) {
          await Share.share(shareText,
              subject: _socialTitleController.text.trim());
        } else {
          await Share.shareXFiles(
            files,
            text: shareText,
            subject: _socialTitleController.text.trim(),
          );
        }
      } catch (_) {
        if (mounted) {
          _showMessage(
              'Préparation enregistrée, mais impossible d’ouvrir le partage natif.',
              error: true);
        }
      }
    }
  }

  Future<bool> _chooseSocialNetworksForShare() async {
    final selected = <String>{..._selectedSocialNetworks};
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  leading: Icon(Icons.share_outlined),
                  title: Text('2. Partager',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'Choisissez un ou plusieurs réseaux. Le partage final sera confirmé par Android.'),
                ),
                ..._socialNetworks.map((network) => CheckboxListTile(
                      dense: true,
                      value: selected.contains(network),
                      title: Text(network),
                      onChanged: (value) => setModalState(() {
                        if (value == true) {
                          selected.add(network);
                        } else {
                          selected.remove(network);
                        }
                      }),
                    )),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: selected.isEmpty
                      ? null
                      : () {
                          _selectedSocialNetworks
                            ..clear()
                            ..addAll(selected);
                          Navigator.pop(sheetContext, true);
                        },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Ouvrir le partage'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  Future<void> _editPropertyMedia(Map<String, dynamic> property) async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) return;
    final propertyId = property['id'];
    if (propertyId == null) return;
    try {
      final fresh = await supabase
          .from('properties')
          .select('id,reference,image_url,image_urls,video_urls')
          .eq('id', propertyId)
          .single();
      property = {...property, ...Map<String, dynamic>.from(fresh)};
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de recharger les médias de cette annonce.',
            error: true);
      }
      return;
    }
    if (!mounted) return;
    List<String> readMediaList(dynamic value) {
      if (value is List) {
        return value
            .whereType<String>()
            .map((url) => url.trim())
            .where((url) => url.isNotEmpty)
            .toList();
      }
      if (value is String && value.trim().startsWith('[')) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is List) return readMediaList(decoded);
        } catch (_) {
          // Une ancienne valeur mal formée est ignorée sans bloquer l’écran.
        }
      }
      return <String>[];
    }

    final photos = readMediaList(property['image_urls']);
    final legacyImageUrl = property['image_url'] as String?;
    if (legacyImageUrl != null &&
        legacyImageUrl.trim().isNotEmpty &&
        !photos.contains(legacyImageUrl)) {
      photos.insert(0, legacyImageUrl);
    }
    final videos = readMediaList(property['video_urls']);
    final photoReplacements = <String, XFile>{};
    final videoReplacements = <String, XFile>{};
    final uploadedPaths = <String>[];
    final addedPhotos = <XFile>[];
    final addedVideos = <XFile>[];
    final reference = property['reference'] as String? ?? 'TDB-MEDIA';
    String? result;
    while (true) {
      result = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Gérer les médias de l’annonce'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                      'Photos (${photos.length + addedPhotos.length}/$_maxPhotos) — la première est la photo principale',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  ...photos.asMap().entries.map((entry) => ListTile(
                        dense: true,
                        leading: SizedBox(
                          width: 52,
                          height: 52,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              entry.value,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => ColoredBox(
                                color: Colors.black12,
                                child: Icon(entry.key == 0
                                    ? Icons.star
                                    : Icons.image_outlined),
                              ),
                            ),
                          ),
                        ),
                        title: Text('Photo ${entry.key + 1}', maxLines: 1),
                        subtitle: Text(
                            photoReplacements[entry.value]?.name ?? entry.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Remplacer cette photo',
                            onPressed: () async {
                              final replacement = await _imagePicker.pickImage(
                                  source: ImageSource.gallery);
                              if (replacement == null ||
                                  !await _validateMedia(replacement,
                                      isVideo: false)) {
                                return;
                              }
                              setDialogState(() =>
                                  photoReplacements[entry.value] = replacement);
                            },
                            icon: const Icon(Icons.swap_horiz, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Monter',
                            onPressed: entry.key == 0
                                ? null
                                : () => setDialogState(() {
                                      final item = photos.removeAt(entry.key);
                                      photos.insert(entry.key - 1, item);
                                    }),
                            icon: const Icon(Icons.arrow_upward, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Descendre',
                            onPressed: entry.key == photos.length - 1
                                ? null
                                : () => setDialogState(() {
                                      final item = photos.removeAt(entry.key);
                                      photos.insert(entry.key + 1, item);
                                    }),
                            icon: const Icon(Icons.arrow_downward, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Retirer cette photo',
                            onPressed: () => setDialogState(() {
                              photos.removeAt(entry.key);
                              photoReplacements.remove(entry.value);
                            }),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ]),
                      )),
                  if (addedPhotos.isNotEmpty) ...[
                    const ListTile(
                        dense: true,
                        title: Text('Photos en attente d’enregistrement')),
                    ...addedPhotos.asMap().entries.map((entry) => ListTile(
                          dense: true,
                          leading: SizedBox(
                            width: 52,
                            height: 52,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.file(
                                File(entry.value.path),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: Colors.black12,
                                  child:
                                      Icon(Icons.add_photo_alternate_outlined),
                                ),
                              ),
                            ),
                          ),
                          title: Text(entry.value.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            tooltip: 'Retirer cette nouvelle photo',
                            onPressed: () => setDialogState(
                                () => addedPhotos.removeAt(entry.key)),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        )),
                  ],
                  if (photos.isEmpty && addedPhotos.isEmpty)
                    const ListTile(title: Text('Aucune photo enregistrée.')),
                  const Divider(),
                  Text(
                      'Vidéos (${videos.length + addedVideos.length}/$_maxVideos)',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  ...videos.asMap().entries.map((entry) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.videocam_outlined),
                        title: Text('Vidéo ${entry.key + 1}'),
                        subtitle: Text(
                            videoReplacements[entry.value]?.name ?? entry.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Remplacer cette vidéo',
                            onPressed: () async {
                              final replacement = await _imagePicker.pickVideo(
                                  source: ImageSource.gallery);
                              if (replacement == null ||
                                  !await _validateMedia(replacement,
                                      isVideo: true)) {
                                return;
                              }
                              setDialogState(() =>
                                  videoReplacements[entry.value] = replacement);
                            },
                            icon: const Icon(Icons.swap_horiz, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Retirer cette vidéo',
                            onPressed: () => setDialogState(() {
                              videos.removeAt(entry.key);
                              videoReplacements.remove(entry.value);
                            }),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ]),
                      )),
                  if (addedVideos.isNotEmpty) ...[
                    const ListTile(
                        dense: true,
                        title: Text('Vidéos en attente d’enregistrement')),
                    ...addedVideos.asMap().entries.map((entry) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.video_file_outlined),
                          title: Text(entry.value.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            tooltip: 'Retirer cette nouvelle vidéo',
                            onPressed: () => setDialogState(
                                () => addedVideos.removeAt(entry.key)),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        )),
                  ],
                  if (videos.isEmpty && addedVideos.isEmpty)
                    const ListTile(title: Text('Aucune vidéo enregistrée.')),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'cancel'),
                  child: const Text('Annuler')),
              TextButton.icon(
                onPressed: () => Navigator.pop(dialogContext, 'addPhotos'),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Ajouter photos'),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pop(dialogContext, 'addVideo'),
                icon: const Icon(Icons.video_call_outlined),
                label: const Text('Ajouter vidéo'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'clearAll'),
                child: const Text('Tout retirer'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, 'save'),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      );
      if (result == 'addPhotos') {
        try {
          final selected = await _imagePicker.pickMultiImage();
          if (!mounted) return;
          final validPhotos = <XFile>[];
          for (final photo in selected) {
            if (await _validateMedia(photo, isVideo: false)) {
              validPhotos.add(photo);
            }
          }
          if (photos.length + addedPhotos.length + validPhotos.length >
              _maxPhotos) {
            _showMessage('Maximum $_maxPhotos photos par annonce.',
                error: true);
          } else {
            addedPhotos.addAll(validPhotos);
          }
        } catch (error) {
          if (mounted) {
            _showMessage('Impossible de sélectionner les photos : $error',
                error: true);
          }
        }
        continue;
      }
      if (result == 'addVideo') {
        try {
          if (videos.length + addedVideos.length >= _maxVideos) {
            _showMessage('Maximum $_maxVideos vidéos par annonce.',
                error: true);
          } else {
            final selected =
                await _imagePicker.pickVideo(source: ImageSource.gallery);
            if (!mounted) return;
            if (selected != null &&
                await _validateMedia(selected, isVideo: true)) {
              addedVideos.add(selected);
            }
          }
        } catch (error) {
          if (mounted) {
            _showMessage('Impossible de sélectionner la vidéo : $error',
                error: true);
          }
        }
        continue;
      }
      break;
    }
    if (result == null || result == 'cancel') return;
    if (!mounted) return;
    if (result == 'clearAll') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Retirer tous les médias ?'),
          content: const Text(
              'Les photos et vidéos ne seront plus visibles sur cette annonce.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler')),
            FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Retirer')),
          ],
        ),
      );
      if (confirmed != true) return;
      photos.clear();
      videos.clear();
      addedPhotos.clear();
      addedVideos.clear();
      photoReplacements.clear();
      videoReplacements.clear();
    } else if (result != 'save') {
      return;
    }
    try {
      for (final photo in addedPhotos) {
        final upload =
            await _uploadMedia(photo, reference: reference, isVideo: false);
        uploadedPaths.add(upload.path);
        photos.add(upload.url);
      }
      for (final video in addedVideos) {
        final upload =
            await _uploadMedia(video, reference: reference, isVideo: true);
        uploadedPaths.add(upload.path);
        videos.add(upload.url);
      }
      for (final entry in photoReplacements.entries) {
        final index = photos.indexOf(entry.key);
        if (index < 0) continue;
        final upload = await _uploadMedia(entry.value,
            reference: reference, isVideo: false);
        uploadedPaths.add(upload.path);
        photos[index] = upload.url;
      }
      for (final entry in videoReplacements.entries) {
        final index = videos.indexOf(entry.key);
        if (index < 0) continue;
        final upload = await _uploadMedia(entry.value,
            reference: reference, isVideo: true);
        uploadedPaths.add(upload.path);
        videos[index] = upload.url;
      }
    } catch (error) {
      await _cleanupMediaPaths(uploadedPaths);
      if (mounted) {
        _showMessage('Impossible de téléverser les médias : $error',
            error: true);
      }
      return;
    }
    try {
      await supabase.from('properties').update({
        'image_url': photos.isEmpty ? null : photos.first,
        'image_urls': photos,
        'video_urls': videos,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', property['id']);
    } catch (error) {
      if (mounted) {
        _showMessage('Impossible d’enregistrer les médias : $error',
            error: true);
      }
      return;
    }
    try {
      await _loadProperties();
      if (mounted) {
        _showMessage(
            'Médias enregistrés : ordre et photo principale mis à jour.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Impossible d’enregistrer les médias : $error',
            error: true);
      }
    }
  }

  Future<void> _togglePropertyVerification(
      Map<String, dynamic> property) async {
    if (!_isAdmin || !_hasPermission('can_verify_properties')) {
      _showMessage('Vous ne disposez pas du droit de vérifier une annonce.',
          error: true);
      return;
    }
    final verified = property['is_verified'] == true;
    try {
      await supabase.from('properties').update({
        'is_verified': !verified,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', property['id']);
      await _loadProperties();
      if (mounted) {
        _showMessage(verified
            ? 'Vérification retirée.'
            : 'Annonce marquée comme vérifiée.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
            'Vérification impossible. Appliquez d’abord la migration trust/audit.',
            error: true);
      }
    }
  }

  Future<void> _togglePublication(Map<String, dynamic> property) async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) return;
    final published = property['status'] == 'published';
    try {
      await supabase.from('properties').update({
        'status': published ? 'rejected' : 'published',
        'published_at':
            published ? null : DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', property['id']);
      await _loadProperties();
      if (mounted) {
        _showMessage(published
            ? 'Annonce retirée du catalogue public.'
            : 'Annonce publiée pour tous les clients.');
      }
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Modification refusée : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de modifier cette annonce.', error: true);
      }
    }
  }

  Future<void> _setAvailability(
      Map<String, dynamic> property, String availabilityStatus) async {
    if (!_isAdmin || !_hasPermission('can_manage_properties')) return;
    try {
      await supabase.from('properties').update({
        'availability_status': availabilityStatus,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', property['id']);
      await _loadProperties();
      if (mounted) _showMessage('Statut du bien mis à jour.');
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Statut refusé : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de modifier le statut.', error: true);
      }
    }
  }

  String _availabilityLabelForAdmin(String status) {
    switch (status) {
      case 'reserved':
        return 'Réservé';
      case 'sold':
        return 'Vendu';
      case 'rented':
        return 'Loué';
      default:
        return 'Disponible';
    }
  }

  Future<void> _editVisitRequest(Map<String, dynamic> request) async {
    if (!_isAdmin || !_hasPermission('can_manage_crm')) return;
    final notesController =
        TextEditingController(text: request['admin_notes'] as String? ?? '');
    var status = request['status'] as String? ?? 'new';
    var assignedTo = request['assigned_to'] as String? ?? '';
    if (!_teamMembers.any((member) => member['email'] == assignedTo)) {
      assignedTo = '';
    }
    try {
      final result =
          await showDialog<({String status, String notes, String assignedTo})>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(request['property_title'] as String? ?? 'Demande'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(request['name'] as String? ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(request['phone'] as String? ?? ''),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Statut'),
                  items: const [
                    DropdownMenuItem(value: 'new', child: Text('Nouveau')),
                    DropdownMenuItem(
                        value: 'contacted', child: Text('À contacter')),
                    DropdownMenuItem(
                        value: 'scheduled', child: Text('Visite prévue')),
                    DropdownMenuItem(value: 'closed', child: Text('Conclu')),
                    DropdownMenuItem(
                        value: 'discarded', child: Text('Sans suite')),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => status = value);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: assignedTo,
                  decoration: const InputDecoration(labelText: 'Attribuer à'),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('Non attribuée')),
                    ..._teamMembers.map((member) => DropdownMenuItem(
                        value: member['email'] as String? ?? '',
                        child:
                            Text(member['full_name'] as String? ?? 'Membre'))),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => assignedTo = value);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                      labelText: 'Note interne', alignLabelWithHint: true),
                ),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, (
                        status: status,
                        notes: notesController.text.trim(),
                        assignedTo: assignedTo
                      )),
                  child: const Text('Enregistrer')),
            ],
          ),
        ),
      );
      if (result == null) return;
      await supabase.from('visit_requests').update({
        'status': result.status,
        'assigned_to': result.assignedTo.isEmpty ? null : result.assignedTo,
        'admin_notes': result.notes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', request['id']);
      await _loadVisitRequests();
      if (mounted) _showMessage('Demande mise à jour.');
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Mise à jour refusée : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de mettre à jour la demande.', error: true);
      }
    } finally {
      notesController.dispose();
    }
  }

  Future<void> _deleteProperty(Map<String, dynamic> property) async {
    if (!_isAdmin || !_hasPermission('can_delete_properties')) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content: Text(property['title'] as String? ?? 'Bien immobilier'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await supabase.from('properties').delete().eq('id', property['id']);
      await _loadProperties();
      if (mounted) _showMessage('Annonce supprimée.');
    } on PostgrestException catch (error) {
      if (mounted) {
        _showMessage('Suppression refusée : ${error.message}', error: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de supprimer cette annonce.', error: true);
      }
    }
  }

  Future<void> _prepareSocialPublication() async {
    if (!_isAdmin || !_hasPermission('can_prepare_social')) return;
    if (_socialTitleController.text.trim().isEmpty ||
        _socialContentController.text.trim().isEmpty ||
        _selectedSocialNetworks.isEmpty) {
      _showMessage('Ajoutez un titre, un contenu et au moins un réseau.',
          error: true);
      return;
    }
    final entry = <String, dynamic>{
      'title': _socialTitleController.text.trim(),
      'content': _socialContentController.text.trim(),
      'networks': _selectedSocialNetworks.toList()..sort(),
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    final prefs = await SharedPreferences.getInstance();
    final previous =
        prefs.getStringList('theday_social_publication_history') ?? <String>[];
    await prefs.setStringList('theday_social_publication_history', [
      jsonEncode(entry),
      ...previous.take(49),
    ]);
    if (!mounted) return;
    setState(() => _publicationHistory =
        [entry, ..._publicationHistory].take(50).toList());
    _showMessage(
        'Préparation enregistrée. Le partage final se fait dans l’application du réseau choisi.');
  }

  Future<void> _loadPublicationHistory() async {
    if (!_isAdmin || !_hasPermission('can_prepare_social')) return;
    final prefs = await SharedPreferences.getInstance();
    final stored =
        prefs.getStringList('theday_social_publication_history') ?? <String>[];
    final entries = <Map<String, dynamic>>[];
    for (final row in stored) {
      try {
        entries.add(Map<String, dynamic>.from(jsonDecode(row) as Map));
      } catch (_) {
        // Ignore malformed local history entries.
      }
    }
    if (mounted) setState(() => _publicationHistory = entries);
  }

  Future<void> _openSocialNetwork(String network) async {
    if (!_isAdmin || !_hasPermission('can_prepare_social')) return;
    final urls = <String, String>{
      'Facebook': 'https://www.facebook.com/',
      'Instagram': 'https://www.instagram.com/',
      'YouTube': 'https://studio.youtube.com/',
      'TikTok': 'https://www.tiktok.com/',
      'X / Twitter': 'https://x.com/compose/post',
      'Telegram': 'https://web.telegram.org/',
      'WhatsApp': 'https://web.whatsapp.com/',
      'LinkedIn': 'https://www.linkedin.com/feed/',
    };
    final url = urls[network];
    if (url != null) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      await Share.share(
          'Préparer et partager cette annonce avec une autre application.');
    }
  }

  Future<void> _loadDashboardStats() async {
    if (!_isAdmin || !_hasPermission('can_view_analytics')) return;
    try {
      final result = await supabase.rpc('get_admin_dashboard_stats');
      if (mounted && result is Map) {
        setState(() => _dashboardStats = Map<String, dynamic>.from(result));
      }
    } catch (_) {
      if (mounted) setState(() => _dashboardStats = {});
    }
  }

  Future<void> _loadAuditLogs() async {
    if (!_isAdmin || !_hasPermission('can_view_audit')) return;
    try {
      final rows = await supabase
          .from('audit_logs')
          .select(
              'id,actor_email,action,entity_type,entity_id,changed_fields,occurred_at')
          .order('occurred_at', ascending: false)
          .limit(50);
      if (mounted) {
        setState(() => _auditLogs =
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
      }
    } catch (_) {
      if (mounted) setState(() => _auditLogs = []);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gérer les annonces'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'Se déconnecter',
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: _checkingAccess
          ? const Center(child: CircularProgressIndicator())
          : !_isAdmin
              ? _buildLogin()
              : _buildAdminPanel(),
    );
  }

  Widget _buildLogin() {
    final signedIn = supabase.auth.currentUser != null;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 20),
        Icon(Icons.lock_person_outlined,
            size: 58, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 14),
        const Text('Accès administrateur',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(
          signedIn
              ? 'Ce compte n’est pas autorisé. Demande à l’Administrateur principal d’ajouter ton e-mail à l’équipe.'
              : 'Utilise l’e-mail ajouté par l’Administrateur principal pour recevoir un lien sécurisé.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail de l’équipe',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: signedIn || _sendingLink ? null : _sendLoginLink,
          icon: _sendingLink
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_outlined),
          label: Text(_sendingLink
              ? 'Envoi en cours…'
              : 'Recevoir le lien de connexion'),
        ),
        if (signedIn) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
        ],
      ],
    );
  }

  Widget _buildAdminSummary() {
    if (!_hasPermission('can_view_analytics')) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: _dashboardStats.isEmpty
            ? const Text('Statistiques indisponibles ou migration requise.')
            : Row(children: [
                Expanded(
                    child: _summaryMetric(
                        '${_dashboardStats['properties'] ?? 0}', 'Biens')),
                Expanded(
                    child: _summaryMetric(
                        '${_dashboardStats['available'] ?? 0}', 'Disponibles')),
                Expanded(
                    child: _summaryMetric(
                        '${_dashboardStats['visits'] ?? 0}', 'Visites')),
                Expanded(
                    child: _summaryMetric(
                        '${_dashboardStats['new_visits'] ?? 0}', 'Nouvelles')),
              ]),
      ),
    );
  }

  Widget _summaryMetric(String value, String label) {
    return Column(children: [
      Text(value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 3),
      Text(label,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
    ]);
  }

  Widget _buildNotifications() {
    if (!_hasPermission('can_manage_crm')) return const SizedBox.shrink();
    final unread = _notifications.where((item) => item['read_at'] == null);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Row(children: [
        const Expanded(
            child: Text('Alertes',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        Text('${unread.length} non lue(s)'),
        IconButton(
            tooltip: 'Actualiser les alertes',
            onPressed: _loadNotifications,
            icon: const Icon(Icons.notifications_outlined)),
      ]),
      if (_notifications.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aucune alerte pour le moment.')))
      else
        ..._notifications.take(8).map((notification) => Card(
              color: notification['read_at'] == null
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: ListTile(
                onTap: () => _markNotificationRead(notification),
                leading: Icon(notification['read_at'] == null
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined),
                title: Text(notification['title'] as String? ?? 'Alerte'),
                subtitle: Text(notification['body'] as String? ?? ''),
              ),
            )),
    ]);
  }

  Widget _buildPropertyReports() {
    if (!_hasPermission('can_review_reports')) return const SizedBox.shrink();
    const labels = {
      'incorrect_information': 'Informations incorrectes',
      'unavailable': 'Bien indisponible',
      'suspected_fraud': 'Suspicion de fraude',
      'inappropriate_content': 'Contenu inapproprié',
      'other': 'Autre',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 20),
      Row(children: [
        const Expanded(
          child: Text('Signalements d’annonces',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        Text(
            '${_propertyReports.where((r) => r['status'] == 'new').length} nouveaux'),
        IconButton(
          tooltip: 'Actualiser les signalements',
          onPressed: _loadPropertyReports,
          icon: const Icon(Icons.flag_outlined),
        ),
      ]),
      if (_propertyReports.isEmpty)
        const Card(
            child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Aucun signalement ou migration non appliquée.'),
        ))
      else
        ..._propertyReports.map((report) {
          final created =
              DateTime.tryParse(report['created_at'] as String? ?? '');
          final status = report['status'] as String? ?? 'new';
          return Card(
              child: Padding(
            padding: const EdgeInsets.all(12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${report['property_reference'] ?? ''} • ${labels[report['reason']] ?? report['reason'] ?? 'Autre'}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                  'Reçu : ${created?.toLocal().toString().substring(0, 16) ?? 'date inconnue'} • $status'),
              if ((report['details'] as String? ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(report['details'] as String),
              ],
              if ((report['reporter_contact'] as String? ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Contact : ${report['reporter_contact']}'),
              ],
              if (_hasPermission('can_review_reports'))
                Wrap(spacing: 8, children: [
                  TextButton(
                      onPressed: status == 'reviewing'
                          ? null
                          : () => _setPropertyReportStatus(report, 'reviewing'),
                      child: const Text('En cours')),
                  TextButton(
                      onPressed: status == 'resolved'
                          ? null
                          : () => _setPropertyReportStatus(report, 'resolved'),
                      child: const Text('Résolu')),
                  TextButton(
                      onPressed: status == 'dismissed'
                          ? null
                          : () => _setPropertyReportStatus(report, 'dismissed'),
                      child: const Text('Classer sans suite')),
                ]),
            ]),
          ));
        }),
    ]);
  }

  Widget _buildPublicationHistory() {
    if (!_hasPermission('can_prepare_social')) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 20),
      Row(children: [
        const Expanded(
            child: Text('Historique des préparations sociales',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        IconButton(
          tooltip: 'Actualiser l’historique',
          onPressed: _loadPublicationHistory,
          icon: const Icon(Icons.history),
        ),
      ]),
      if (_publicationHistory.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aucune préparation sociale enregistrée.')))
      else
        ..._publicationHistory.take(8).map((entry) {
          final date = DateTime.tryParse(entry['created_at'] as String? ?? '');
          final networks = (entry['networks'] as List<dynamic>? ?? [])
              .whereType<String>()
              .join(', ');
          return Card(
            child: ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(entry['title'] as String? ?? 'Publication préparée'),
              subtitle: Text(
                  '$networks • ${date?.toLocal().toString().substring(0, 16) ?? ''}\n${entry['content'] ?? ''}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              isThreeLine: true,
            ),
          );
        }),
    ]);
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'administrator':
        return 'Administrateur';
      case 'owner':
        return 'Propriétaire';
      default:
        return 'Annonceur';
    }
  }

  Future<void> _showTeamMemberForm({Map<String, dynamic>? member}) async {
    if (!_isPrincipalAdmin) {
      _showMessage('Seul l’Administrateur principal peut gérer l’équipe.',
          error: true);
      return;
    }
    final nameController =
        TextEditingController(text: member?['full_name'] as String? ?? '');
    final emailController =
        TextEditingController(text: member?['email'] as String? ?? '');
    final phoneController =
        TextEditingController(text: member?['phone'] as String? ?? '');
    var role = member?['role'] as String? ?? 'agent';
    var isActive = member?['active'] != false;
    final permissions = <String, bool>{
      for (final key in _permissionKeys.keys) key: member?[key] == true,
    };
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(member == null
              ? 'Ajouter un membre'
              : 'Modifier la fonction et les droits'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                    labelText: 'Nom complet *',
                    prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    labelText: 'E-mail *',
                    prefixIcon: Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Fonction'),
                items: const [
                  DropdownMenuItem(
                      value: 'administrator', child: Text('Administrateur')),
                  DropdownMenuItem(value: 'agent', child: Text('Annonceur')),
                  DropdownMenuItem(value: 'owner', child: Text('Propriétaire')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: isActive,
                title: const Text('Membre actif (peut se connecter)'),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) =>
                    setDialogState(() => isActive = value == true),
              ),
              const SizedBox(height: 18),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Autorisations explicites',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 4),
              const Text(
                'La fonction est une étiquette. Un nouveau membre ne reçoit aucun droit automatiquement.',
                style: TextStyle(fontSize: 12),
              ),
              ..._permissionKeys.entries.map((entry) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: permissions[entry.key] ?? false,
                    title:
                        Text(entry.value, style: const TextStyle(fontSize: 13)),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (value) => setDialogState(
                        () => permissions[entry.key] = value == true),
                  )),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                final email = emailController.text.trim().toLowerCase();
                if (nameController.text.trim().isEmpty ||
                    !email.contains('@')) {
                  _showMessage('Indiquez un nom et un e-mail valides.',
                      error: true);
                  return;
                }
                try {
                  final payload = {
                    'full_name': nameController.text.trim(),
                    'email': email,
                    'phone': phoneController.text.trim(),
                    'role': role,
                    'active': isActive,
                    for (final entry in _permissionKeys.entries)
                      entry.key: member == null
                          ? false
                          : permissions[entry.key] == true,
                  };
                  if (member == null) {
                    await supabase.from('app_team_members').insert(payload);
                  } else {
                    await supabase
                        .from('app_team_members')
                        .update(payload)
                        .eq('id', member['id']);
                  }
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } on PostgrestException catch (error) {
                  _showMessage('Enregistrement refusé : ${error.message}',
                      error: true);
                } catch (_) {
                  _showMessage('Impossible d’enregistrer ce membre.',
                      error: true);
                }
              },
              child: Text(member == null ? 'Ajouter' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    if (result == true) await _loadTeamMembers();
  }

  Future<void> _deactivateTeamMember(Map<String, dynamic> member) async {
    if (!_isPrincipalAdmin) {
      _showMessage('Seul l’Administrateur principal peut désactiver un membre.',
          error: true);
      return;
    }
    try {
      await supabase
          .from('app_team_members')
          .update({'active': false}).eq('id', member['id']);
      await _loadTeamMembers();
      if (mounted) _showMessage('Membre désactivé.');
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible de désactiver ce membre.', error: true);
      }
    }
  }

  Widget _buildTeamMembers() {
    if (!_isPrincipalAdmin) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Row(children: [
        const Expanded(
            child: Text('Équipe',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        Text('${_teamMembers.length}'),
        if (_isPrincipalAdmin)
          IconButton(
              tooltip: 'Ajouter un membre',
              onPressed: () => _showTeamMemberForm(),
              icon: const Icon(Icons.person_add_alt_1_outlined)),
        IconButton(
            tooltip: 'Actualiser l’équipe',
            onPressed: _loadTeamMembers,
            icon: const Icon(Icons.refresh)),
      ]),
      if (_teamMembers.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aucun membre actif ou table équipe non migrée.')))
      else
        ..._teamMembers.map((member) => ListTile(
              dense: true,
              leading: CircleAvatar(
                child: Icon(member['role'] == 'administrator'
                    ? Icons.admin_panel_settings_outlined
                    : member['role'] == 'owner'
                        ? Icons.key_outlined
                        : Icons.campaign_outlined),
              ),
              title: Text(member['full_name'] as String? ?? 'Membre'),
              subtitle: Text(
                  '${member['email'] ?? ''} • ${_roleLabel(member['role'] as String? ?? 'agent')} • ${member['active'] == true ? 'Actif' : 'Désactivé'}'),
              trailing: _isPrincipalAdmin
                  ? PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') {
                          _showTeamMemberForm(member: member);
                        }
                        if (action == 'deactivate') {
                          _deactivateTeamMember(member);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'edit', child: Text('Modifier la fonction')),
                        if (member['active'] == true)
                          const PopupMenuItem(
                              value: 'deactivate', child: Text('Désactiver')),
                      ],
                    )
                  : null,
            )),
    ]);
  }

  Widget _buildVisitRequests() {
    if (!_hasPermission('can_manage_crm')) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Row(children: [
        const Expanded(
            child: Text('Demandes de visite',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        Text('${_visitRequests.length}'),
        IconButton(
            tooltip: 'Actualiser les demandes',
            onPressed: _loadVisitRequests,
            icon: const Icon(Icons.refresh)),
      ]),
      if (_visitRequests.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aucune demande de visite pour le moment.')))
      else
        ..._visitRequests.map((request) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _editVisitRequest(request),
                title: Text(request['name'] as String? ?? 'Client'),
                subtitle: Text(
                    '${request['phone'] ?? ''} • ${request['property_reference'] ?? ''}\n${request['property_title'] ?? ''} • ${request['status'] ?? 'new'}'),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
              ),
            )),
    ]);
  }

  Widget _adminPropertyThumbnail(Map<String, dynamic> property) {
    final urls = (property['image_urls'] as List<dynamic>? ?? [])
        .whereType<String>()
        .where((url) => url.startsWith('https://'));
    final imageUrl = (property['image_url'] as String?) ??
        (urls.isNotEmpty ? urls.first : null);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 60,
        height: 60,
        child: imageUrl == null
            ? const ColoredBox(
                color: Color(0xffeeeeee),
                child: Icon(Icons.home_work_outlined),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: Color(0xffeeeeee),
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
      ),
    );
  }

  List<Map<String, dynamic>> _filteredSavedProperties() {
    final query = _savedPropertiesSearch.trim().toLowerCase();
    final filtered = _properties.where((property) {
      final status = property['status'] == 'published' ? 'published' : 'hidden';
      final availability =
          property['availability_status'] as String? ?? 'available';
      final matchesQuery = query.isEmpty ||
          [
            property['title'],
            property['reference'],
            property['location'],
            property['price'],
          ].any((value) =>
              value?.toString().toLowerCase().contains(query) ?? false);
      return matchesQuery &&
          (_publicationFilter == 'all' || status == _publicationFilter) &&
          (_availabilityFilter == 'all' || availability == _availabilityFilter);
    }).toList();
    if (_propertySort == 'price') {
      filtered.sort((a, b) =>
          (a['price'] as String? ?? '').compareTo(b['price'] as String? ?? ''));
    } else if (_propertySort == 'title') {
      filtered.sort((a, b) =>
          (a['title'] as String? ?? '').compareTo(b['title'] as String? ?? ''));
    } else {
      filtered.sort((a, b) => (b['created_at'] as String? ?? '')
          .compareTo(a['created_at'] as String? ?? ''));
    }
    return filtered;
  }

  Widget _adminSectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool expanded,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(subtitle),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: const Icon(Icons.expand_more),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminPanel() {
    final visibleProperties = _filteredSavedProperties();
    return RefreshIndicator(
      onRefresh: () async {
        await _loadProperties();
        await _loadVisitRequests();
        await _loadTeamMembers();
        await _loadNotifications();
        await _loadPublicationHistory();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _isPrincipalAdmin
                  ? 'Accès : Administrateur principal — tous les droits.'
                  : 'Profil indicatif : ${_roleLabel(_teamRole)}. Les droits effectifs sont accordés individuellement par l’Administrateur principal.',
            ),
          ),
          const SizedBox(height: 12),
          if (_hasPermission('can_view_analytics')) ...[
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              IconButton(
                tooltip: 'Actualiser les statistiques',
                onPressed: _loadDashboardStats,
                icon: const Icon(Icons.analytics_outlined),
              ),
            ]),
            _buildAdminSummary(),
            const SizedBox(height: 16),
          ],
          const Text('Accès rapide',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (_hasPermission('can_manage_properties'))
            _adminSectionCard(
              icon: Icons.add_home_work_outlined,
              title: 'Créer et publier un bien',
              subtitle: 'Nouvelle annonce, photos, prix et publication',
              expanded: _showNewProperty,
              onTap: () => setState(() => _showNewProperty = !_showNewProperty),
            ),
          if (_hasPermission('can_prepare_social'))
            _adminSectionCard(
              icon: Icons.share_outlined,
              title: 'Réseaux sociaux',
              subtitle: 'Montage 4:5, logo et partage manuel',
              expanded: _showSocialTools,
              onTap: () => setState(() => _showSocialTools = !_showSocialTools),
            ),
          if (_hasPermission('can_manage_crm'))
            _adminSectionCard(
              icon: Icons.people_alt_outlined,
              title: 'CRM et alertes',
              subtitle: 'Demandes de visite, clients et notifications',
              expanded: _showCrm,
              onTap: () => setState(() => _showCrm = !_showCrm),
            ),
          if (_hasPermission('can_start_missions') ||
              _hasPermission('can_view_all_missions'))
            _adminSectionCard(
              icon: Icons.location_on_outlined,
              title: 'Missions terrain',
              subtitle: 'GPS, synchronisation et suivi de l’équipe',
              expanded: _showMissions,
              onTap: () => setState(() => _showMissions = !_showMissions),
            ),
          if (_hasPermission('can_review_reports') ||
              _hasPermission('can_view_audit'))
            _adminSectionCard(
              icon: Icons.assessment_outlined,
              title: 'Rapports et audit',
              subtitle: 'Signalements, historique et contrôle',
              expanded: _showReports,
              onTap: () => setState(() => _showReports = !_showReports),
            ),
          if (_isPrincipalAdmin)
            _adminSectionCard(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Équipe et permissions',
              subtitle: 'Membres, droits et sécurité',
              expanded: _showTeam,
              onTap: () => setState(() => _showTeam = !_showTeam),
            ),
          if (_canSeeProperties)
            _adminSectionCard(
              icon: Icons.view_list_outlined,
              title: 'Annonces enregistrées',
              subtitle: 'Rechercher et gérer les biens existants',
              expanded: _showSavedProperties,
              onTap: () =>
                  setState(() => _showSavedProperties = !_showSavedProperties),
            ),
          const SizedBox(height: 10),
          if (_hasPermission('can_prepare_social') && _showSocialTools)
            Card(
              child: ListTile(
                leading: Icon(Icons.movie_creation_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: const Text('Studio photo et vidéo',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(
                    'Photos 4:5 sans texte ni logo ajouté, vidéos et son'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MediaStudioPage()),
                ),
              ),
            ),
          const SizedBox(height: 18),
          if (_hasPermission('can_prepare_social') && _showSocialTools) ...[
            const Text('Publication réseaux sociaux',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: _socialTitleController,
              decoration: const InputDecoration(
                  labelText: 'Titre de la publication',
                  prefixIcon: Icon(Icons.title)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _socialContentController,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'Texte ou description',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined)),
            ),
            const SizedBox(height: 12),
            const Text('Réseaux sélectionnés',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _socialNetworks
                  .map((network) => FilterChip(
                        label: Text(network),
                        selected: _selectedSocialNetworks.contains(network),
                        onSelected: (selected) => setState(() => selected
                            ? _selectedSocialNetworks.add(network)
                            : _selectedSocialNetworks.remove(network)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _prepareSocialPublication,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Préparer la publication'),
            ),
            const SizedBox(height: 14),
            const Text('Accès rapide aux réseaux',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Card(
              child: Column(
                children: _socialNetworks
                    .map((network) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.public),
                          title: Text(network),
                          trailing: const Icon(Icons.open_in_new, size: 18),
                          onTap: () => _openSocialNetwork(network),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (_hasPermission('can_manage_properties') && _showNewProperty) ...[
            const Text('Nouvelle annonce',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: _locationController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'Commune / quartier *',
                  prefixIcon: Icon(Icons.location_on_outlined)),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type de bien'),
              items: _propertyTypes
                  .map((value) =>
                      DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _type = value);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _transactionType,
              decoration: const InputDecoration(labelText: 'Transaction'),
              items: const [
                DropdownMenuItem(value: 'sale', child: Text('Vente')),
                DropdownMenuItem(value: 'rent', child: Text('Location')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _transactionType = value);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _availabilityStatus,
              decoration:
                  const InputDecoration(labelText: 'Disponibilité du bien'),
              items: const [
                DropdownMenuItem(value: 'available', child: Text('Disponible')),
                DropdownMenuItem(value: 'reserved', child: Text('Réservé')),
                DropdownMenuItem(value: 'sold', child: Text('Vendu')),
                DropdownMenuItem(value: 'rented', child: Text('Loué')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _availabilityStatus = value);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priceController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'Prix affiché * (ex. 1 200 USD/mois)',
                  prefixIcon: Icon(Icons.attach_money)),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Montant numérique'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: const InputDecoration(labelText: 'Devise'),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('USD')),
                    DropdownMenuItem(value: 'CDF', child: Text('CDF')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _currency = value);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _bedroomsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Chambres'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _areaController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Surface (m²)'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: _dimensionsController,
              decoration:
                  const InputDecoration(labelText: 'Dimensions (facultatif)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amenitiesController,
              decoration: const InputDecoration(
                  labelText: 'Équipements séparés par des virgules',
                  hintText: 'Parking, eau, électricité'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Description', alignLabelWithHint: true),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _imageUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'Lien photo HTTPS (facultatif)',
                  prefixIcon: Icon(Icons.image_outlined)),
            ),
            const SizedBox(height: 10),
            _buildMediaPicker(),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _saving ? null : _choosePublicationTarget,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.publish),
              label: Text(_saving ? 'Publication…' : 'Publier…'),
            ),
          ],
          if (_hasPermission('can_view_all_missions') && _showMissions) ...[
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: Icon(Icons.map_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: const Text('Suivi distant des missions'),
                subtitle: const Text(
                    'Missions et positions synchronisées de toute l’équipe'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminFieldMissionsPage()),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          if (_hasPermission('can_start_missions') && _showMissions)
            Card(
              child: ListTile(
                leading: Icon(Icons.gps_fixed,
                    color: Theme.of(context).colorScheme.primary),
                title: const Text('Missions terrain',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(
                    'Suivi GPS déclaré avec accord et synchronisation hors ligne'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FieldMissionsPage()),
                ),
              ),
            ),
          if (_showCrm) _buildVisitRequests(),
          if (_showCrm) _buildNotifications(),
          if (_showReports) _buildPropertyReports(),
          if (_showSocialTools) _buildPublicationHistory(),
          if (_showReports && _hasPermission('can_view_audit')) ...[
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(
                  child: Text('Journal d’audit',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton(
                  onPressed: _loadAuditLogs,
                  tooltip: 'Actualiser le journal',
                  icon: const Icon(Icons.history)),
            ]),
            ..._auditLogs.map((entry) => ListTile(
                  dense: true,
                  title: Text(
                      '${entry['action'] ?? ''} • ${entry['entity_type'] ?? ''}'),
                  subtitle: Text(
                      '${entry['actor_email'] ?? ''} • ${entry['entity_id'] ?? ''} • ${entry['occurred_at'] ?? ''}'),
                )),
          ],
          if (_showTeam) _buildTeamMembers(),
          if (_showSavedProperties && _canSeeProperties) ...[
            Row(children: [
              const Expanded(
                  child: Text('Annonces enregistrées',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold))),
              Text('${_properties.length}'),
            ]),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Rechercher une annonce',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (value) =>
                  setState(() => _savedPropertiesSearch = value),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              DropdownButton<String>(
                value: _publicationFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('Tous les états')),
                  DropdownMenuItem(value: 'published', child: Text('Publiées')),
                  DropdownMenuItem(value: 'hidden', child: Text('Retirées')),
                ],
                onChanged: (value) =>
                    setState(() => _publicationFilter = value ?? 'all'),
              ),
              DropdownButton<String>(
                value: _availabilityFilter,
                items: const [
                  DropdownMenuItem(
                      value: 'all', child: Text('Toutes disponibilités')),
                  DropdownMenuItem(
                      value: 'available', child: Text('Disponible')),
                  DropdownMenuItem(value: 'reserved', child: Text('Réservé')),
                  DropdownMenuItem(value: 'sold', child: Text('Vendu')),
                  DropdownMenuItem(value: 'rented', child: Text('Loué')),
                ],
                onChanged: (value) =>
                    setState(() => _availabilityFilter = value ?? 'all'),
              ),
              DropdownButton<String>(
                value: _propertySort,
                items: const [
                  DropdownMenuItem(
                      value: 'recent', child: Text('Plus récentes')),
                  DropdownMenuItem(value: 'title', child: Text('Titre A–Z')),
                  DropdownMenuItem(value: 'price', child: Text('Prix')),
                ],
                onChanged: (value) =>
                    setState(() => _propertySort = value ?? 'recent'),
              ),
            ]),
            const SizedBox(height: 8),
            if (_properties.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                          'Aucune annonce enregistrée dans la base pour le moment.')))
            else
              ...visibleProperties.map((property) {
                final published = property['status'] == 'published';
                final availability =
                    property['availability_status'] as String? ?? 'available';
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: _adminPropertyThumbnail(property),
                    title:
                        Text(property['title'] as String? ?? 'Bien immobilier'),
                    subtitle: Text(
                        '${property['reference'] ?? ''} • ${property['location'] ?? ''}\n${property['price'] ?? ''} • ${published ? 'Publié' : 'Retiré'} • ${_availabilityLabelForAdmin(availability)} • ${property['is_verified'] == true ? 'Vérifié' : 'Non vérifié'}'),
                    isThreeLine: true,
                    trailing: Wrap(
                      spacing: 0,
                      children: [
                        if (_hasPermission('can_verify_properties'))
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: property['is_verified'] == true
                                ? 'Retirer la vérification'
                                : 'Marquer comme vérifié',
                            onPressed: () =>
                                _togglePropertyVerification(property),
                            icon: Icon(
                              property['is_verified'] == true
                                  ? Icons.verified
                                  : Icons.verified_outlined,
                              color: property['is_verified'] == true
                                  ? Colors.green.shade700
                                  : null,
                            ),
                          ),
                        if (_hasPermission('can_manage_properties'))
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Modifier le texte',
                            onPressed: () => _editProperty(property),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        if (_hasPermission('can_manage_properties'))
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Modifier les photos et vidéos',
                            onPressed: () => _editPropertyMedia(property),
                            icon: const Icon(Icons.perm_media_outlined),
                          ),
                        if (_hasPermission('can_manage_properties'))
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: published
                                ? 'Retirer du catalogue'
                                : 'Publier pour tous',
                            onPressed: () => _togglePublication(property),
                            icon: Icon(
                              published
                                  ? Icons.visibility_off_outlined
                                  : Icons.publish,
                              color: published
                                  ? Colors.orange.shade800
                                  : Colors.green.shade700,
                            ),
                          ),
                        if (_hasPermission('can_manage_properties'))
                          PopupMenuButton<String>(
                            tooltip: 'Disponibilité',
                            onSelected: (value) =>
                                _setAvailability(property, value),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'available',
                                  child: Text('Disponible')),
                              PopupMenuItem(
                                  value: 'reserved', child: Text('Réservé')),
                              PopupMenuItem(
                                  value: 'sold', child: Text('Vendu')),
                              PopupMenuItem(
                                  value: 'rented', child: Text('Loué')),
                            ],
                            icon: const Icon(Icons.sell_outlined),
                          ),
                        if (_hasPermission('can_delete_properties'))
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Supprimer',
                            onPressed: () => _deleteProperty(property),
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            if (_hasMoreProperties)
              Center(
                child: TextButton.icon(
                  onPressed:
                      _loadingMoreProperties ? null : _loadMoreProperties,
                  icon: _loadingMoreProperties
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.expand_more),
                  label: Text(
                      _loadingMoreProperties ? 'Chargement…' : 'Charger plus'),
                ),
              ),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
