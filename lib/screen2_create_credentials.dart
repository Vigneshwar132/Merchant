import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'screen0.dart';

class Screen2CreateCredentials extends StatefulWidget {
  final String accountNumber;
  final String phoneNumber;

  const Screen2CreateCredentials({
    super.key,
    required this.accountNumber,
    required this.phoneNumber,
  });

  @override
  State<Screen2CreateCredentials> createState() => _Screen2CreateCredentialsState();
}

class _Screen2CreateCredentialsState extends State<Screen2CreateCredentials> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _createAccount() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1️⃣ Check if username already exists
      final existing = await FirebaseFirestore.instance
          .collection('active_merchants')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Username already taken")),
        );
        setState(() => _isLoading = false);
        return;
      }

      // 2️⃣ Fetch email from merchants collection
      String? merchantEmail;
      final merchantQuery = await FirebaseFirestore.instance
          .collection('merchants')
          .where('accountNumber', isEqualTo: widget.accountNumber)
          .where('phoneNumber', isEqualTo: widget.phoneNumber)
          .limit(1)
          .get();

      if (merchantQuery.docs.isNotEmpty) {
        merchantEmail = merchantQuery.docs.first['email'];
      }

      // 3️⃣ Add new active merchant with email
      await FirebaseFirestore.instance.collection('active_merchants').add({
        'username': username,
        'password': password,
        'accountNumber': widget.accountNumber,
        'phoneNumber': widget.phoneNumber,
        'email': merchantEmail,
        'BankBalance': 0,
        'MerchantWalletBalance': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Account created successfully")),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const Screen0(),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text('Create Credentials', style: TextStyle(color: Colors.black)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Text(
              "Account Number: ${widget.accountNumber}",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                hintText: "Choose Username",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: "Choose Password",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _createAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("CREATE ACCOUNT"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
