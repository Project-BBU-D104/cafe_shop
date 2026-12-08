import 'package:flutter/material.dart';
import 'package:frontend/controllers/login_controller.dart';
import 'package:frontend/screen/auth/widgets/email_field.dart';
import 'package:frontend/screen/auth/widgets/password_field.dart';
import 'package:frontend/screen/auth/widgets/sign_in_button.dart';

class LoginForm extends StatelessWidget {
  final LoginController loginCtr;

  const LoginForm({super.key, required this.loginCtr});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EmailField(controller: loginCtr.emailController),

        const SizedBox(height: 11),

        PasswordField(controller: loginCtr.passwordController),

        const SizedBox(height: 14),

        SignInButton(loginCtr: loginCtr),
      ],
    );
  }
}
