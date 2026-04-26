import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final exercises = [
      {'label': 'Exercício 1', 'route': '/exercicio1', 'icon': Icons.looks_one_rounded},
      {'label': 'Exercício 2', 'route': '/exercicio2', 'icon': Icons.looks_two_rounded},
      {'label': 'Exercício 3', 'route': '/exercicio3', 'icon': Icons.looks_3_rounded},
      {'label': 'Exercício 4', 'route': '/exercicio4', 'icon': Icons.looks_4_rounded},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercícios Flutter'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),

            Text(
              'Selecione um Exercício',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Escolha abaixo qual exercício deseja abrir.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 40),

            Expanded(
              child: ListView.separated(
                itemCount: exercises.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final exercise = exercises[index];
                  return FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushNamed(exercise['route'] as String);
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: Icon(exercise['icon'] as IconData, size: 28),
                    label: Text(exercise['label'] as String),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}