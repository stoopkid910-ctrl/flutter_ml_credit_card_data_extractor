import 'package:card_scanner/animation/fade_animation.dart';
import 'package:card_scanner/utils/card_input_formatter.dart';
import 'package:card_scanner/utils/month_year_picker.dart';
import 'package:card_scanner/widgets/credit_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ResultPage extends StatefulWidget {
  final String cardNumber;
  final String expiryDate;

  const ResultPage({
    super.key,
    required this.cardNumber,
    required this.expiryDate,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  late String cardNumber;
  late String expiryDate;
  late final TextEditingController _cardController;
  late final TextEditingController _expiryController;

  static const int animateDelay = 450;

  @override
  void initState() {
    super.initState();
    cardNumber = widget.cardNumber;
    expiryDate = widget.expiryDate;
    _cardController = TextEditingController(text: cardNumber);
    _expiryController = TextEditingController(text: expiryDate);
  }

  void onTapExpiryDate() async {
    final result = await showExpiryPicker(context, expiryDate);
    if (result != null) {
      setState(() {
        expiryDate = result;
        _expiryController.text = result;
      });
    }
  }

  @override
  void dispose() {
    _cardController.dispose();
    _expiryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Color(0xFF17213A),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F7EF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: Color(0xFF27A66F),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "Scanned",
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF27845F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                "Review details",
                style: GoogleFonts.manrope(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF17213A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Confirm the scanned information below.",
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  color: const Color(0xFF7B8496),
                ),
              ),
              const SizedBox(height: 24),
              FadeAnimation(
                delay: const Duration(milliseconds: 0),
                child: Hero(
                  tag: 'scanner',
                  child: Material(
                    type: MaterialType.transparency,
                    child: CreditCardWidget(
                      cardNumber: cardNumber,
                      expiryDate: expiryDate,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              FadeAnimation(
                delay: const Duration(milliseconds: animateDelay),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Card Number",
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF47546A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextFormField(
                      controller: _cardController,
                      onChanged: (value) {
                        setState(() => cardNumber = value);
                      },
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                        CardNumberInputFormatter(),
                      ],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: "XXXX XXXX XXXX XXXX",
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              FadeAnimation(
                delay: const Duration(milliseconds: animateDelay + 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Expiry Date",
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF47546A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextFormField(
                      readOnly: true,
                      onTap: onTapExpiryDate,
                        controller: _expiryController,
                      decoration: InputDecoration(
                        hintText: "MM/YY",
                        suffixIcon: const Icon(Icons.calendar_month),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 50),

              FadeAnimation(
                delay: const Duration(milliseconds: animateDelay + 100),
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Card details saved"),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text("Confirm Card"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
