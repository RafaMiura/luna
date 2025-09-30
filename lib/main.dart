import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

/// Aplicativo Principal
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Game App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const GameListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// Configuração da API
class ApiConfig {
  static const String baseUrl =
      "https://videogames-api-bbf46be3e1a8.herokuapp.com";

  static String games() => "$baseUrl/games";
  static String gameById(int id) => "$baseUrl/games/$id";
  static String banners() => "$baseUrl/banners";
}

/// Modelo de Jogo
class Game {
  final int? id;
  final String name;
  final String genre;
  final String platform;
  final String imageUrl;

  Game({
    this.id,
    required this.name,
    required this.genre,
    required this.platform,
    required this.imageUrl,
  });

  factory Game.fromJson(Map<String, dynamic> json) {
    return Game(
      id: json['id'],
      name: json['name'],
      genre: json['genre'],
      platform: json['platform'],
      imageUrl: json['imageUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "genre": genre,
      "platform": platform,
      "imageUrl": imageUrl,
    };
  }
}

/// Tela 1 — Lista de Jogos com Slider de Banners
class GameListScreen extends StatefulWidget {
  const GameListScreen({super.key});

  @override
  State<GameListScreen> createState() => _GameListScreenState();
}

class _GameListScreenState extends State<GameListScreen> {
  List<Game> games = [];
  List<String> banners = [];
  bool isLoading = true;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
    autoScrollSlider();
  }

  Future<void> fetchData() async {
    await Future.wait([fetchGames(), fetchBanners()]);
    setState(() => isLoading = false);
  }

  Future<void> fetchGames() async {
    try {
      final response = await http.get(Uri.parse(ApiConfig.games()));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        games = data.map((e) => Game.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint("Erro ao buscar jogos: $e");
    }
  }

  Future<void> fetchBanners() async {
    try {
      final response = await http.get(Uri.parse(ApiConfig.banners()));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        banners = List<String>.from(data);
      }
    } catch (e) {
      debugPrint("Erro ao buscar banners: $e");
    }
  }

  void autoScrollSlider() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 3));
      if (_pageController.hasClients && banners.isNotEmpty) {
        _currentPage = (_currentPage + 1) % banners.length;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeIn,
        );
      }
      return true;
    });
  }

  void goToForm({Game? game}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameFormScreen(game: game)),
    );
    setState(() => isLoading = true);
    fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lista de Jogos")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (banners.isNotEmpty)
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: banners.length,
                      itemBuilder: (context, index) {
                        return Image.network(
                          banners[index],
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Text("Erro ao carregar imagem"),
                            );
                          },
                        );
                      },
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: games.length,
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return ListTile(
                        leading: Image.network(
                          game.imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.error),
                        ),
                        title: Text(game.name),
                        subtitle: Text("${game.genre} - ${game.platform}"),
                        onTap: () => goToForm(game: game),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => goToForm(),
      ),
    );
  }
}

/// Tela 2 — Formulário de Jogo
class GameFormScreen extends StatefulWidget {
  final Game? game;

  const GameFormScreen({super.key, this.game});

  @override
  State<GameFormScreen> createState() => _GameFormScreenState();
}

class _GameFormScreenState extends State<GameFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final genreController = TextEditingController();
  final platformController = TextEditingController();
  final imageUrlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.game != null) {
      nameController.text = widget.game!.name;
      genreController.text = widget.game!.genre;
      platformController.text = widget.game!.platform;
      imageUrlController.text = widget.game!.imageUrl;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    genreController.dispose();
    platformController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  Future<void> saveGame() async {
    if (!_formKey.currentState!.validate()) return;

    final game = Game(
      id: widget.game?.id,
      name: nameController.text,
      genre: genreController.text,
      platform: platformController.text,
      imageUrl: imageUrlController.text,
    );

    try {
      if (widget.game == null) {
        await http.post(
          Uri.parse(ApiConfig.games()),
          headers: {"Content-Type": "application/json"},
          body: json.encode(game.toJson()),
        );
      } else {
        await http.put(
          Uri.parse(ApiConfig.gameById(widget.game!.id!)),
          headers: {"Content-Type": "application/json"},
          body: json.encode(game.toJson()),
        );
      }
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Erro ao salvar jogo: $e");
    }
  }

  Future<void> deleteGame() async {
    if (widget.game == null) return;
    try {
      await http.delete(Uri.parse(ApiConfig.gameById(widget.game!.id!)));
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Erro ao excluir jogo: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.game != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "Editar Jogo" : "Novo Jogo")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Nome"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Preencha o nome" : null,
              ),
              TextFormField(
                controller: genreController,
                decoration: const InputDecoration(labelText: "Gênero"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Preencha o gênero" : null,
              ),
              TextFormField(
                controller: platformController,
                decoration: const InputDecoration(labelText: "Plataforma"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Preencha a plataforma" : null,
              ),
              TextFormField(
                controller: imageUrlController,
                decoration: const InputDecoration(labelText: "URL da Imagem"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Preencha a URL" : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              if (imageUrlController.text.isNotEmpty)
                Image.network(
                  imageUrlController.text,
                  height: 150,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Text("URL inválida"),
                ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: saveGame, child: const Text("Salvar")),
              if (isEditing)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: deleteGame,
                  child: const Text("Excluir"),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
