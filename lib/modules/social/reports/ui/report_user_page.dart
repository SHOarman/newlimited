import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_bloc.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_event.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_state.dart';

class ReportUserPage extends StatelessWidget {
  final String reportedProfileId;
  final String accessToken;

  final ValueNotifier<String> _selectedReasonNotifier = ValueNotifier<String>("fake_profile");
  final TextEditingController _descController = TextEditingController();

  final List<Map<String, String>> _reasons = const [
    {"display": "Fake Profile", "value": "fake_profile"},
    {"display": "Spam", "value": "spam"},
    {"display": "Harassment", "value": "harassment"},
    {"display": "Inappropriate Content", "value": "inappropriate"},
    {"display": "Other", "value": "other"},
  ];

  ReportUserPage({
    super.key,
    required this.reportedProfileId,
    required this.accessToken,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ReportBloc(getIt()),
      child: Builder(
        builder: (context) => BlocConsumer<ReportBloc, ReportState>(
          listener: (context, state) {
            if (state is ReportSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message), backgroundColor: Colors.green),
              );
              Navigator.pop(context);
            }
            if (state is ReportFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.error), backgroundColor: Colors.red),
              );
            }
          },
          builder: (context, state) {
            return Scaffold(
              backgroundColor: Colors.white,
              appBar: AppBar(
                title: const Text("Report User", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                backgroundColor: Colors.white,
                elevation: 0.5,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
                iconTheme: const IconThemeData(color: Color(0xfff50083)),
              ),
              body: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Why are you reporting this profile?",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),

                        // Reason Selection
                        Expanded(
                          child: ListView(
                            children: [
                              ValueListenableBuilder<String>(
                                valueListenable: _selectedReasonNotifier,
                                builder: (context, selectedReason, _) {
                                  return RadioGroup<String>(
                                    groupValue: selectedReason,
                                    onChanged: (val) {
                                      if (val != null) _selectedReasonNotifier.value = val;
                                    },
                                    child: Column(
                                      children: _reasons.map((r) => RadioListTile<String>(
                                        title: Text(r['display']!),
                                        value: r['value']!,
                                        activeColor: const Color(0xfff50083),
                                      )).toList(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              const Text("Description", style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _descController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: "Provide more details...",
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: state is ReportLoading ? null : () {
                              context.read<ReportBloc>().add(SubmitReport(
                                reportedProfileId: reportedProfileId,
                                reason: _selectedReasonNotifier.value,
                                description: _descController.text,
                                fileType: "image",
                                fileUrl: "image.jpg",
                              ));
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xfff50083),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text("Submit Report",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state is ReportLoading)
                    const Center(child: CircularProgressIndicator(color: Color(0xfff50083))),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}