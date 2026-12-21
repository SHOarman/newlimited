abstract class PollCreateEvent {}

class PollQuestionChanged extends PollCreateEvent {
  final String question;
  PollQuestionChanged(this.question);
}

class PollOptionChanged extends PollCreateEvent {
  final int index;
  final String value;
  PollOptionChanged(this.index, this.value);
}

class AddPollOption extends PollCreateEvent {}

class RemovePollOption extends PollCreateEvent {
  final int index;
  RemovePollOption(this.index);
}

class SubmitPoll extends PollCreateEvent {
  final String audience;
  SubmitPoll({this.audience = 'Public'});
}
