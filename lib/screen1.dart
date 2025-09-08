import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'merchant_otp_screen.dart';

class Screen1 extends StatefulWidget {
  const Screen1({super.key});

  @override
  State<Screen1> createState() => _Screen1State();
}

class _Screen1State extends State<Screen1> {
  final _accountNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _captchaController = TextEditingController();

  late Country _selectedCountry;
  bool isAccountValid = false;
  bool isPhoneValid = false;
  bool isCaptchaValid = false;
  bool isLoading = false;
  int maxPhoneDigits = 10;
  String generatedCaptcha = "";

  @override
  void initState() {
    super.initState();
    _selectedCountry = Country(
      phoneCode: '91',
      countryCode: 'IN',
      e164Sc: 0,
      geographic: true,
      level: 1,
      name: 'India',
      example: '9123456789',
      displayName: 'India',
      displayNameNoCountryCode: 'India',
      e164Key: '',
    );
    maxPhoneDigits = _selectedCountry.example.length;
    _generateCaptcha();
  }

  void _generateCaptcha() {
    const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    setState(() {
      generatedCaptcha = List.generate(6, (index) {
        final code =
        chars[(DateTime.now().millisecondsSinceEpoch + index) % chars.length];
        return code;
      }).join();
    });
  }

  void _showCountryPicker() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (Country country) {
        setState(() {
          _selectedCountry = country;
          maxPhoneDigits = country.example.length;
          _phoneController.clear();
          isPhoneValid = false;
        });
      },
    );
  }

  Future<void> _proceedActivation() async {
    final accountNumber = _accountNumberController.text.trim();
    final phone = _phoneController.text.trim();
    final phoneNumberFull = '+${_selectedCountry.phoneCode}$phone';

    setState(() => isLoading = true);

    try {
      final query = await FirebaseFirestore.instance
          .collection('merchants')
          .where('accountNumber', isEqualTo: accountNumber)
          .where('phoneNumber', isEqualTo: phoneNumberFull)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Account number or phone number invalid")),
        );
        setState(() => isLoading = false);
        return;
      }

      final merchantData = query.docs.first.data();
      final merchantEmail = merchantData['email'];

      // ✅ Generate one OTP
      final otp = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000)).toString();

      // ✅ Save OTP request for Cloud Function to send via both channels
      await FirebaseFirestore.instance.collection('otp_requests').add({
        'phoneNumber': phoneNumberFull,
        'email': merchantEmail,
        'otp': otp,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // ✅ Navigate to OTP screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MerchantOTPScreen(
            phoneNumber: phoneNumberFull,
            isFromActivation: true,
            accountNumber: accountNumber,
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isFormValid =
        isAccountValid && isPhoneValid && isCaptchaValid && !isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Activate Merchant Account",
            style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter your account number and registered phone number",
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _accountNumberController,
              keyboardType: TextInputType.number,
              maxLength: 12,
              decoration: const InputDecoration(
                hintText: "Enter Account Number",
                counterText: "",
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                setState(() => isAccountValid = val.length == 12);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                GestureDetector(
                  onTap: _showCountryPicker,
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text(_selectedCountry.flagEmoji,
                            style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 6),
                        Text('+${_selectedCountry.phoneCode}',
                            style: const TextStyle(fontSize: 18)),
                        const Icon(Icons.arrow_drop_down, color: Colors.black),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.number,
                    maxLength: maxPhoneDigits,
                    decoration: const InputDecoration(
                      hintText: "Enter Phone Number",
                      counterText: "",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      setState(() => isPhoneValid = val.length == maxPhoneDigits);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.grey.shade300,
                    child: Center(
                      child: Text(
                        generatedCaptcha,
                        style: const TextStyle(
                          fontSize: 20,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _generateCaptcha,
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _captchaController,
              decoration: const InputDecoration(
                hintText: "Enter Captcha",
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  isCaptchaValid =
                      value.trim().toUpperCase() == generatedCaptcha;
                });
              },
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: size.width,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  isFormValid ? Colors.black : Colors.grey.shade300,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isFormValid ? _proceedActivation : null,
                child: isLoading
                    ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : const Text(
                  "PROCEED",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
