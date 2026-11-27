import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:shortnewsbd/Components/custom_snackbar.dart';
import 'package:shortnewsbd/presentation/pages/shell/shell_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SentOtpView extends StatefulWidget {
  const SentOtpView({super.key});

  @override
  State<SentOtpView> createState() => _SentOtpViewState();
}

class _SentOtpViewState extends State<SentOtpView> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _isSendingOtp = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _showOtpDialog() {
    _otpController.clear();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool isVerifyingOtp = false;
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(28.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.mark_email_read_rounded,
                          size: 40,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Verify Code",
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          children: [
                            const TextSpan(
                              text: "We've sent a 6-digit code to\n",
                            ),
                            TextSpan(
                              text: _phoneController.text,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        autofocus: true,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 8,
                          color: colorScheme.primary,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        decoration: InputDecoration(
                          hintText: "••••••",
                          hintStyle: TextStyle(
                            color: colorScheme.onSurface.withValues(
                              alpha: 0.15,
                            ),
                            letterSpacing: 8,
                          ),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.3),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: colorScheme.primary,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: isVerifyingOtp
                                  ? null
                                  : () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(
                                "Cancel",
                                style: TextStyle(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                              onPressed: isVerifyingOtp
                                  ? null
                                  : () async {
                                      if (_otpController.text.length == 6) {
                                        await verifyOTP(
                                          context,
                                          _otpController.text,
                                          (isLoading) {
                                            setState(() {
                                              isVerifyingOtp = isLoading;
                                            });
                                          },
                                        );
                                      } else {
                                        CustomSnackBar.showError(
                                          title: "Invalid OTP",
                                          message:
                                              "Please enter the 6-digit code sent to your phone.",
                                        );
                                      }
                                    },
                              child: isVerifyingOtp
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimary,
                                      ),
                                    )
                                  : const Text(
                                      "Verify",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _extractValue(String body, String key) {
    final startIndex = body.indexOf(key);
    if (startIndex != -1) {
      final substring = body.substring(startIndex);
      final endIndex = substring.indexOf('\n');
      if (endIndex != -1) {
        return substring.substring(key.length, endIndex).trim();
      }
      return substring.substring(key.length).trim();
    }
    return '';
  }

  Future<void> sendOTP(
    BuildContext context,
    TextEditingController controller,
  ) async {
    setState(() {
      _isSendingOtp = true;
    });

    SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
    String mobile = controller.text.trim();
    sharedPreferences.setString("MOBILE_NUMBER", mobile);

    Map<String, String> data = {'user_mobile': mobile};

    try {
      final response = await http
          .post(Uri.parse('https://buffercall.xyz/KHOBOR_SENT.php'), body: data)
          .timeout(const Duration(seconds: 15));

      setState(() {
        _isSendingOtp = false;
      });

      if (response.statusCode == 200) {
        var body = response.body;

        if (body.isEmpty) {
          CustomSnackBar.showError(message: 'Empty response from server');
          return;
        }

        final statusCode = _extractValue(body, 'Status code').trim();
        final result = statusCode.replaceAll(":", "").trim();

        if (result == "S1000") {
          print(body);

          final ref = _extractValue(body, 'Reference number');
          final refResult = ref.replaceAll(":", "").trim();
          sharedPreferences.setString("REFERENCE_NUMBER", refResult);
          _showOtpDialog();
        } else if (result == "E1351") {
          print(body);

          Get.offAll(() => const ShellPage());
          CustomSnackBar.showSuccess(message: 'Welcome Back!');
        } else {
          print(body);
          String errorMsg = 'Please Enter a valid Robi/Airtel Number';
          if (result.isEmpty && body.length < 100) {
            errorMsg = "Server Error: $body";
          }
          CustomSnackBar.showError(message: errorMsg);
        }
      } else {
        CustomSnackBar.showError(
          message: 'Server Error: ${response.statusCode}',
        );
      }
    } on SocketException {
      setState(() {
        _isSendingOtp = false;
      });
      CustomSnackBar.showError(
        message: 'Network Issue: Check your internet connection',
      );
    } on TimeoutException {
      setState(() {
        _isSendingOtp = false;
      });
      CustomSnackBar.showError(
        message: 'Connection timed out. Please try again.',
      );
    } catch (e) {
      setState(() {
        _isSendingOtp = false;
      });
      CustomSnackBar.showError(message: 'Error: ${e.toString()}');
    }
  }

  Future<void> verifyOTP(
    BuildContext dialogContext,
    String otp,
    Function(bool) setLoading,
  ) async {
    setLoading(true);
    SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
    final referenceNumber = sharedPreferences.getString("REFERENCE_NUMBER");

    if (referenceNumber == null) {
      setLoading(false);
      CustomSnackBar.showError(message: "Reference number not found");
      return;
    }

    Map<String, String> data = {"referenceNo": referenceNumber, "otp": otp};

    try {
      final response = await http
          .post(
            Uri.parse('https://buffercall.xyz/KHOBOR_VERIFY.php'),
            body: data,
          )
          .timeout(const Duration(seconds: 15));

      setLoading(false);

      if (response.statusCode == 200) {
        var body = response.body;
        final statusCode = _extractValue(body, 'Status code').trim();
        final result = statusCode.replaceAll(":", "").trim();

        if (result == "S1000") {
          if (dialogContext.mounted) {
            Navigator.pop(dialogContext); // Close dialog
            SharedPreferences prefs = await SharedPreferences.getInstance();
            await prefs.setString("USER_PHONE", _phoneController.text);
            await prefs.setBool("IS_SUBSCRIBED", true);

            Get.offAll(() => const ShellPage());
            CustomSnackBar.showSuccess(
              title: "Success",
              message: "Successfully Subscribed",
            );
          }
        } else {
          CustomSnackBar.showError(message: 'Enter a valid OTP');
        }
      } else {
        CustomSnackBar.showError(
          message: 'Server Error: ${response.statusCode}',
        );
      }
    } on SocketException {
      setLoading(false);
      CustomSnackBar.showError(
        message: 'Network Issue: Check your internet connection',
      );
    } on TimeoutException {
      setLoading(false);
      CustomSnackBar.showError(
        message: 'Connection timed out. Please try again.',
      );
    } catch (e) {
      setLoading(false);
      CustomSnackBar.showError(message: 'Error: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28.0,
                  vertical: 20,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Illustration Container
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.phonelink_ring_rounded,
                            size: 64,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Title & Subtitle
                      Text(
                        "Verify Your Number",
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          "Enter your mobile number to receive a 6-digit verification code.",
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Phone Input Label
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            "Mobile Number",
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),

                      // Phone Input
                      TextFormField(
                        controller: _phoneController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter your phone number";
                          }
                          if (value.length != 11) {
                            return "Phone number must be 11 digits";
                          }
                          if (!value.startsWith("01")) {
                            return "Enter a valid BD number";
                          }
                          return null;
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText: "01X XXXX XXXX",
                          hintStyle: TextStyle(
                            color: colorScheme.onSurface.withValues(alpha: 0.3),
                            fontWeight: FontWeight.normal,
                            letterSpacing: 0.5,
                          ),
                          prefixIcon: Icon(
                            Icons.phone_iphone_rounded,
                            size: 22,
                            color: colorScheme.primary,
                          ),
                          filled: true,
                          fillColor: colorScheme.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colorScheme.outline.withValues(alpha: 0.2),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colorScheme.outline.withValues(alpha: 0.2),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: colorScheme.error),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colorScheme.error,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Verify Button
                      Container(
                        width: double.infinity,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.primary.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isSendingOtp
                              ? null
                              : () async {
                                  if (_formKey.currentState!.validate()) {
                                    await sendOTP(context, _phoneController);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            disabledBackgroundColor: colorScheme.primary
                                .withValues(alpha: 0.6),
                          ),
                          child: _isSendingOtp
                              ? SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimary,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Send Code",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward_rounded, size: 20),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Footer text
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.3,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.5,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Service charge for Robi/Airtel ৳2.78 (include VAT+SD+SC) daily",
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
