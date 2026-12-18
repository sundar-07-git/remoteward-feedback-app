import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/feedback/feedback_bloc.dart';
import '../../data/models/feedback_entry.dart';
import '../widgets/common.dart';

/// Screen 2: details of the person giving feedback.
class UserDetailsScreen extends StatefulWidget {
  final UserDetails initial;
  const UserDetailsScreen({super.key, required this.initial});

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final _email = TextEditingController(text: widget.initial.email);
  late final _contact = TextEditingController(text: widget.initial.contact);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<FeedbackBloc>().add(UserDetailsSubmitted(UserDetails(
          name: _name.text.trim(),
          email: _email.text.trim(),
          contact: _contact.text.trim(),
        )));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
        children: [
          const StepHeader(
            index: 0,
            eyebrow: 'Step 1 of 3',
            title: 'Who is reporting?',
            subtitle: 'We\'ll use this to follow up on the issue.',
          ),
          const SizedBox(height: 26),
          StaggerIn(children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_rounded)),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the user\'s name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.alternate_email_rounded)),
              validator: (v) {
                final s = v?.trim() ?? '';
                return RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(s) ? null : 'Enter a valid email';
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _contact,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _next(),
              decoration: const InputDecoration(labelText: 'Contact number', prefixIcon: Icon(Icons.phone_rounded)),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                return digits.length >= 10 && digits.length <= 13 ? null : 'Enter a valid phone number';
              },
            ),
            const SizedBox(height: 28),
            PrimaryButton(label: 'Continue', icon: Icons.arrow_forward_rounded, onPressed: _next),
          ]),
        ],
      ),
    );
  }
}
