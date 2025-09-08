import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'merchant_otp_screen.dart';
import 'screen1.dart'; // Activate Account screen

class Screen0 extends StatefulWidget {
  const Screen0({super.key});

  @override
  State<Screen0> createState() => _Screen0State();
}

class _Screen0State extends State<Screen0> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();
  String generatedCaptcha = "";
  bool isCaptchaValid = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _generateCaptcha();
  }

  void _generateCaptcha() {
    const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    setState(() {
      generatedCaptcha = List.generate(6, (index) {
        final code = chars[(DateTime.now().millisecondsSinceEpoch + index) % chars.length];
        return code;
      }).join();
    });
  }

  Future<void> _login() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty || !isCaptchaValid) return;

    setState(() => isLoading = true);

    try {
      // 1️⃣ Get merchant from active_merchants
      final query = await FirebaseFirestore.instance
          .collection('active_merchants')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid username or password")),
        );
        setState(() => isLoading = false);
        return;
      }

      final merchantData = query.docs.first.data();
      final storedPassword = merchantData['password'];
      final phoneNumber = merchantData['phoneNumber'];
      final accountNumber = merchantData['accountNumber'];

      if (storedPassword != password) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid username or password")),
        );
        setState(() => isLoading = false);
        return;
      }

      if (phoneNumber == null || phoneNumber.toString().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No phone number linked to account")),
        );
        setState(() => isLoading = false);
        return;
      }

      // 2️⃣ Fetch email from merchants collection using accountNumber
      String? merchantEmail;
      if (accountNumber != null && accountNumber.toString().isNotEmpty) {
        final merchantDoc = await FirebaseFirestore.instance
            .collection('merchants')
            .where('accountNumber', isEqualTo: accountNumber)
            .limit(1)
            .get();

        if (merchantDoc.docs.isNotEmpty) {
          merchantEmail = merchantDoc.docs.first['email'];
        }
      }

      // 3️⃣ Generate OTP
      final otp =
      (100000 + (DateTime.now().millisecondsSinceEpoch % 900000)).toString();

      // 4️⃣ Store OTP in `otp_requests` with phone & email
      await FirebaseFirestore.instance.collection('otp_requests').add({
        'phoneNumber':
        phoneNumber.startsWith('+') ? phoneNumber : '+91$phoneNumber',
        'email': merchantEmail, // ✅ now fetched from merchants
        'otp': otp,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 5️⃣ Navigate to OTP screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MerchantOTPScreen(
            phoneNumber:
            phoneNumber.startsWith('+') ? phoneNumber : '+91$phoneNumber',
            isFromActivation: false,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }


  void _activateAccount() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const Screen1()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text("Merchant Login", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),

            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(hintText: "Username", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(hintText: "Password", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.grey.shade300,
                    child: Center(
                      child: Text(
                        generatedCaptcha,
                        style: const TextStyle(fontSize: 20, letterSpacing: 2, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.refresh), onPressed: _generateCaptcha),
              ],
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _captchaController,
              decoration: const InputDecoration(hintText: "Enter Captcha", border: OutlineInputBorder()),
              onChanged: (value) {
                setState(() {
                  isCaptchaValid = value.trim().toUpperCase() == generatedCaptcha;
                });
              },
            ),
            const SizedBox(height: 25),

            SizedBox(
              width: size.width,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCaptchaValid ? Colors.black : Colors.grey.shade400,
                  foregroundColor: Colors.white,
                ),
                onPressed: isCaptchaValid && !isLoading ? _login : null,
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Login"),
              ),
            ),
            const SizedBox(height: 15),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("New Merchant? ", style: TextStyle(fontSize: 14, color: Colors.black87)),
                TextButton(
                  onPressed: _activateAccount,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text("Activate", style: TextStyle(fontSize: 14, color: Colors.blue, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
