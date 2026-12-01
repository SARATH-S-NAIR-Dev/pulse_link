import 'package:equatable/equatable.dart';

enum BleMessageDirection { sent, received }

class BleMessageEntity extends Equatable {
  final String text;
  final BleMessageDirection direction;
  final DateTime timestamp;

  const BleMessageEntity({
    required this.text,
    required this.direction,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [text, direction, timestamp];
}
