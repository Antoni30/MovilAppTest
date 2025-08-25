import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/counter.dart';

part 'counter_event.dart';
part 'counter_state.dart';

class CounterBloc extends Bloc<CounterEvent, CounterState> {
  
  CounterBloc() : super(const CounterState(counter: Counter(value: 0))) {
    on<CounterIncrement>(_onIncrement);
    on<CounterDecrement>(_onDecrement);
    on<CounterReset>(_onReset);
  }

  void _onIncrement(CounterIncrement event, Emitter<CounterState> emit) {
    emit(CounterState(counter: state.counter.increment()));
  }

  void _onDecrement(CounterDecrement event, Emitter<CounterState> emit) {
    emit(CounterState(counter: state.counter.decrement()));
  }

  void _onReset(CounterReset event, Emitter<CounterState> emit) {
    emit(CounterState(counter: state.counter.reset()));
  }
}