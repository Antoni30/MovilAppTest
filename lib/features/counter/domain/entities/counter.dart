import 'package:equatable/equatable.dart';

class Counter extends Equatable {
  final int value;

  const Counter({required this.value});

  Counter increment() {
    return Counter(value: value + 1);
  }

  Counter decrement() {
    return Counter(value: value - 1);
  }

  Counter reset() {
    return const Counter(value: 0);
  }

  @override
  List<Object> get props => [value];
}