import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'merchant_home_screen.dart';
import 'screen2_create_credentials.dart';

class MerchantOTPScreen extends StatefulWidget {
  final String phoneNumber;
  final bool isFromActivation;
  final String? accountNumber;
  const MerchantOTPScreen({
    super.key,
    required this.phoneNumber,
    required this.isFromActivation,
    this.accountNumber,
  });

  @override
  State<MerchantOTPScreen> createState() => _MerchantOTPScreenState();
}

class _MerchantOTPScreenState extends State<MerchantOTPScreen> {
  final _otpController = TextEditingController();
  String _otp = '';
  bool _sending = false;
  bool _verifying = false;

  int _resendSeconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    assert(
    widget.isFromActivation
        ? (widget.accountNumber != null &&
        widget.accountNumber!.isNotEmpty)
        : true,
    'accountNumber is required in activation flow',
    );
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendSeconds > 0) {
        setState(() => _resendSeconds--);
      } else {
        t.cancel();
      }
    });
  }

  Future<void> _resendOtp() async {
    setState(() => _sending = true);
    try {
      final newOtp = (100000 +
          (DateTime.now().millisecondsSinceEpoch % 900000))
          .toString();

      await FirebaseFirestore.instance.collection('otp_requests').add({
        'phoneNumber': widget.phoneNumber,
        'otp': newOtp,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP resent')),
      );
      _startTimer();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to resend OTP: $e')),
      );
    } finally {
      setState(() => _sending = false);
    }
  }

  Future<void> _verifyManually() async {
    if (_otp.length != 6) return;

    setState(() => _verifying = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('otp_requests')
          .where('phoneNumber', isEqualTo: widget.phoneNumber)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        throw 'No OTP found';
      }

      final latestOtp = snap.docs.first['otp'];
      if (_otp == latestOtp) {
        _onOtpVerified();
      } else {
        throw 'Invalid OTP';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      setState(() {
        _otp = '';
        _otpController.clear();
      });
    } finally {
      setState(() => _verifying = false);
    }
  }

  Future<void> _onOtpVerified() async {
    if (!mounted) return;

    if (widget.isFromActivation) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Screen2CreateCredentials(
            accountNumber: widget.accountNumber!,
            phoneNumber: widget.phoneNumber,
          ),
        ),
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MerchantHomeScreen()),
            (_) => false,
      );
    }
  }

  Widget _otpBoxes(String text) {
    return Row(
      children: List.generate(6, (i) {
        final c = i < text.length ? text[i] : '';
        return Container(
          width: 42,
          height: 50,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
                color: c.isNotEmpty ? Colors.black : Colors.grey.shade300,
                width: 2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            c,
            style: const TextStyle(
                fontSize: 20,
                color: Colors.black,
                fontWeight: FontWeight.w700),
          ),
        );
      }),
    );
  }

  String _formatPhone(String p) {
    if (p.startsWith('+91') && p.length > 3) {
      return '+91 ${p.substring(3)}';
    }
    return p;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text('Verify OTP', style: TextStyle(color: Colors.black)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              const Text(
                'Verify your mobile number',
                style: TextStyle(
                    color: Colors.black,
                    fontSize: 22,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'This verifies your identity and helps you securely use FacePe',
                style: TextStyle(color: Colors.black54, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Text(
                'Enter OTP sent to ${_formatPhone(widget.phoneNumber)}',
                style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              Stack(
                children: [
                  _otpBoxes(_otp),
                  TextField(
                    controller: _otpController,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                        color: Colors.transparent, fontSize: 1),
                    cursorColor: Colors.black,
                    decoration: const InputDecoration(
                        counterText: '', border: InputBorder.none),
                    onChanged: (val) {
                      setState(() => _otp = val);
                      if (val.length == 6 && !_verifying) {
                        _verifyManually();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: _resendSeconds > 0
                    ? Text('Resend OTP in $_resendSeconds',
                    style: const TextStyle(color: Colors.black54))
                    : TextButton(
                  onPressed: _sending ? null : _resendOtp,
                  child: const Text('Resend OTP',
                      style: TextStyle(color: Colors.black)),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed:
                  (_otp.length == 6 && !_verifying) ? _verifyManually : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (_otp.length == 6 && !_verifying)
                        ? Colors.black
                        : Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _verifying
                      ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : const Text('PROCEED',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
