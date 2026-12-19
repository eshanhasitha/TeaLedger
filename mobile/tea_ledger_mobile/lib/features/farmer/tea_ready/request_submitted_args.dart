import 'tea_ready_model.dart';

class RequestSubmittedArgs {
  const RequestSubmittedArgs({required this.request, this.collectorName});

  final TeaReadyRequest request;

  final String? collectorName;
}
