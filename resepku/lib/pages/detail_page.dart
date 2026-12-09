
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resepku/models/recipe.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/services/recipe_service.dart';
import 'package:resepku/widgets/recipe_hero.dart';
import 'package:cached_network_image/cached_network_image.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.recipe});

  final Recipe recipe;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage>
    with SingleTickerProviderStateMixin {
  late int _servings;

  // Animation controller untuk efek hati
  late final AnimationController _heartController;
  late final Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();

    _servings = widget.recipe.servings;

    // Inisialisasi animasi hati
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _heartScale = Tween<double>(
      begin: 0.0,
      end: 1.2,
    ).animate(
      CurvedAnimation(
        parent: _heartController,
        curve: Curves.elasticOut,
      ),
    );
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  // Ketuk dua kali untuk menambahkan resep ke favorit
  void _onDoubleTapPhoto() {
    final favoriteProvider = context.read<FavoriteProvider>();

    // Hanya menambahkan jika belum menjadi favorit
    if (!favoriteProvider.isFavorite(widget.recipe)) {
      favoriteProvider.toggle(widget.recipe);
    }

    // Jalankan animasi hati
    _heartController.forward(from: 0.0);
  }

  void _addServing() {
    setState(() => _servings++);
  }

  void _removeServing() {
    if (_servings > 1) {
      setState(() => _servings--);
    }
  }

  // Latihan 2 — Ubah nama resep (PUT /recipes/{id})
  Future<void> _editName() async {
    final controller = TextEditingController(
      text: widget.recipe.name,
    );

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah nama resep'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama resep',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim(),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (newName == null || newName.isEmpty || !mounted) return;

    try {
      final updated = await context.read<RecipeService>().updateRecipe(
            widget.recipe.id,
            name: newName,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nama diubah menjadi "${updated.name}" (simulasi server).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah: $e')),
      );
    }
  }

  // Latihan 2 — Hapus resep (DELETE /recipes/{id})
  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus resep?'),
        content: Text(
          'Yakin ingin menghapus "${widget.recipe.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final isDeleted =
          await context.read<RecipeService>().deleteRecipe(
                widget.recipe.id,
              );

      if (!mounted) return;

      if (isDeleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '"${widget.recipe.name}" dihapus (simulasi server).',
            ),
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Server tidak menghapus resep.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final totalCalories = recipe.caloriesPerServing * _servings;

    final isFavorite =
        context.watch<FavoriteProvider>().isFavorite(recipe);

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                recipe.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

              // Foto resep dengan fitur double tap dan animasi hati
              background: GestureDetector(
                onDoubleTap: _onDoubleTapPhoto,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RecipeHero(
                      recipeId: recipe.id,
                      child: CachedNetworkImage(
                        imageUrl: recipe.image,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholder: (context, url) => ColoredBox(
                          color: Theme.of(context)
                              .colorScheme.surfaceContainerHighest,
                          child: const Center(
                            child: Icon(Icons.restaurant_menu),
                          ),
                        ),
                        errorWidget: (context, url, error) =>
                            const ColoredBox(
                          color: Colors.black12,
                          child: Center(
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),

                    // Animasi hati ketika foto diketuk dua kali
                    AnimatedBuilder(
                      animation: _heartController,
                      builder: (context, child) {
                        if (!_heartController.isAnimating) {
                          return const SizedBox.shrink();
                        }

                        return ScaleTransition(
                          scale: _heartScale,
                          child: const Icon(
                            Icons.favorite,
                            size: 96,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              // Tombol favorit manual
              IconButton(
                icon: Icon(
                  isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
                onPressed: () {
                  context.read<FavoriteProvider>().toggle(recipe);
                },
              ),

              // Menu opsi resep
              PopupMenuButton<String>(
                tooltip: 'Opsi resep',
                onSelected: (value) {
                  if (value == 'edit') _editName();
                  if (value == 'delete') _delete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Ubah nama'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus'),
                  ),
                ],
              ),
            ],
          ),

          // Informasi resep
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${recipe.cuisine} - ${recipe.difficulty} - '
                    '${recipe.totalTimeMinutes} menit',
                    style: textTheme.bodyLarge,
                  ),
                ),

                const SizedBox(height: 16),

                // Pengaturan jumlah porsi
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Text(
                            'Porsi',
                            style: textTheme.titleMedium,
                          ),
                          const Spacer(),
                          IconButton.filledTonal(
                            onPressed:
                                _servings > 1 ? _removeServing : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            child: Text(
                              '$_servings',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _addServing,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Total kalori
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Total kalori: $totalCalories kkal',
                    style: textTheme.titleMedium,
                  ),
                ),

                const SizedBox(height: 24),

                // Daftar bahan
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Bahan',
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),

          // List bahan resep
          SliverList.builder(
            itemCount: recipe.ingredients.length,
            itemBuilder: (context, index) {
              final item = recipe.ingredients[index];

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(item),
                ),
              );
            },
          ),

          // Judul langkah memasak
          if (recipe.instructions.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Text(
                  'Langkah',
                  style: textTheme.titleLarge,
                ),
              ),
            ),

          // List langkah memasak
          SliverList.builder(
            itemCount: recipe.instructions.length,
            itemBuilder: (context, index) {
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 12,
                  child: Text('${index + 1}'),
                ),
                title: Text(recipe.instructions[index]),
              );
            },
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
        ],
      ),
    );
  }
}
