import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLogin = true; 
  bool _isLoading = false; 

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Заполните все поля");
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await _authService.login(email, password);
      } else {
        await _authService.register(email, password);
      }
    
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showError("Произошла неизвестная ошибка");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showError("Введите email для сброса пароля");
      return;
    }
    try {
      await _authService.resetPassword(email);
      _showSuccess("Ссылка для сброса отправлена на почту");
    } catch (e) {
      _showError("Ошибка при сбросе пароля");
    }
  }


  void _handleAuthError(FirebaseAuthException e) {
    String message = "Ошибка авторизации";
    if (e.code == 'user-not-found') message = "Пользователь не найден";
    if (e.code == 'wrong-password') message = "Неверный пароль";
    if (e.code == 'email-already-in-use') message = "Этот email уже занят";
    if (e.code == 'invalid-email') message = "Некорректный формат email";
    if (e.code == 'weak-password') message = "Слишком простой пароль";
    
    _showError(message);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isLogin ? "Вход" : "Регистрация")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder()),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _passController,
              decoration: const InputDecoration(labelText: "Пароль", border: OutlineInputBorder()),
              obscureText: true, // Скрывает пароль
            ),
            const SizedBox(height: 20),
            
            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: Text(_isLogin ? "Войти" : "Создать аккаунт"),
                    ),
                  ),
            
            const SizedBox(height: 10),
            

            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(_isLogin ? "Нет аккаунта? Зарегистрироваться" : "Уже есть аккаунт? Войти"),
            ),


            if (_isLogin)
              TextButton(
                onPressed: _resetPassword,
                child: const Text("Забыли пароль?"),
              ),
          ],
        ),
      ),
    );
  }
}