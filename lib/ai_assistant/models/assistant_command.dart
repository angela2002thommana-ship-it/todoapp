class AssistantCommand {
  final String intent;
  final List<String> examples;
  final String response;

  const AssistantCommand({
    required this.intent,
    required this.examples,
    required this.response,
  });

  factory AssistantCommand.fromJson(Map<String, dynamic> json) {
    return AssistantCommand(
      intent: json['intent'] as String,
      examples: List<String>.from(json['examples'] as List),
      response: json['response'] as String,
    );
  }
}
