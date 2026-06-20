import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelplineScreen extends StatelessWidget {
  const HelplineScreen({super.key});

  Future<void> _makeCall(String number) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: number,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> helplines = [
      {'name': 'Police', 'number': '100', 'desc': 'Emergency Police Assistance'},
      {'name': 'Ambulance', 'number': '102', 'desc': 'Emergency Medical Services'},
      {'name': 'Fire Brigade', 'number': '101', 'desc': 'Fire and Rescue Services'},
      {'name': 'Women Helpline', 'number': '1091', 'desc': 'Women Safety & Domestic Abuse'},
      {'name': 'Child Helpline', 'number': '1098', 'desc': 'Child Protection Services'},
      {'name': 'Disaster Management', 'number': '108', 'desc': 'Emergency Response Service'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Helplines'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: helplines.length,
        itemBuilder: (context, index) {
          final helpline = helplines[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: Colors.red.shade50,
                radius: 30,
                child: Icon(Icons.phone_in_talk_rounded, color: Colors.red.shade700, size: 30),
              ),
              title: Text(
                helpline['name']!,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(
                helpline['desc']!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.call, color: Colors.green, size: 32),
                onPressed: () => _makeCall(helpline['number']!),
              ),
              onTap: () => _makeCall(helpline['number']!),
            ),
          );
        },
      ),
    );
  }
}
