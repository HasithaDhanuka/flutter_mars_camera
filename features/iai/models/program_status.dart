/// IAI Protocol B 213Hで取得するSELプログラムの状態。
class ProgramStatus {
  const ProgramStatus({
    required this.programNumber,
    required this.isStarted,
    required this.stepNumber,
    required this.errorCode,
    required this.errorStepNumber,
  });

  final int programNumber;
  final bool isStarted;
  final int stepNumber;
  final int errorCode;
  final int errorStepNumber;
}
