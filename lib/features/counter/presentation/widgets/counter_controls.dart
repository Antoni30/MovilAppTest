import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/counter_bloc.dart';

class CounterControls extends StatelessWidget {
  const CounterControls({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton.icon(
          onPressed: () => context.read<CounterBloc>().add(CounterDecrement()),
          icon: const Icon(Icons.remove),
          label: const Text(''),
        ),
        ElevatedButton.icon(
          onPressed: () => context.read<CounterBloc>().add(CounterReset()),
          icon: const Icon(Icons.refresh),
          label: const Text('Reset'),
        ),
        ElevatedButton.icon(
          onPressed: () => context.read<CounterBloc>().add(CounterIncrement()),
          icon: const Icon(Icons.add),
          label: const Text(''),
        ),
      ],
    );
  }
}