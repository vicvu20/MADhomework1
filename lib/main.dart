import 'package:flutter/material.dart';

void main() => runApp(const CalculatorApp());

class CalculatorApp extends StatefulWidget {
  const CalculatorApp({super.key});

  @override
  State<CalculatorApp> createState() => _CalculatorAppState();
}

class _CalculatorAppState extends State<CalculatorApp> {
  // ===== Feature 1: Theme Toggle =====
  bool _isDark = false;

  // ===== Calculator State =====
  String _display = "0";
  String _currentInput = "";
  double? _operand1;
  String? _op; // "+", "-", "*", "/"
  bool _justEvaluated = false;
  bool _errorState = false;

  // ===== Helpers =====
  bool get _hasOperator => _op != null;

  bool _isDigit(String s) => RegExp(r'^\d$').hasMatch(s);

  void _setError(String message) {
    setState(() {
      _display = message;
      _currentInput = "";
      _operand1 = null;
      _op = null;
      _justEvaluated = false;
      _errorState = true;
    });
  }

  void _clearCurrent() {
    // ===== Feature 2: C/AC =====
    setState(() {
      if (_errorState) {
        // If showing error, AC
        _display = "0";
        _currentInput = "";
        _operand1 = null;
        _op = null;
        _justEvaluated = false;
        _errorState = false;
        return;
      }

      // C clears current input only (if mid-entry); otherwise AC
      if (_currentInput.isNotEmpty) {
        _currentInput = "";
        _display = _operand1 != null ? _formatNumber(_operand1!) : "0";
      } else {
        // AC resets everything
        _display = "0";
        _currentInput = "";
        _operand1 = null;
        _op = null;
        _justEvaluated = false;
      }
    });
  }

  String _formatNumber(double v) {
    // Avoid trailing .0
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  void _appendDigit(String d) {
    setState(() {
      if (_errorState) {
        // start fresh after error
        _errorState = false;
        _operand1 = null;
        _op = null;
        _currentInput = "";
        _display = "0";
      }

      if (_justEvaluated && !_hasOperator) {
        // typing after result starts a new calculation
        _operand1 = null;
        _currentInput = "";
        _display = "0";
        _justEvaluated = false;
      }

      // prevent leading zeros like "0002"
      if (_currentInput == "0") _currentInput = "";
      _currentInput += d;
      _display = _currentInput.isEmpty ? "0" : _currentInput;
    });
  }

  void _chooseOperator(String op) {
    setState(() {
      if (_errorState) return;

      // If no input and no operand, ignore
      if (_operand1 == null && _currentInput.isEmpty) return;

      // If we have operand1 but no new input, just replace operator
      if (_operand1 != null && _currentInput.isEmpty) {
        _op = op;
        _justEvaluated = false;
        return;
      }

      // If we have current input, set it as operand1 (or evaluate chained op)
      final inputVal = double.tryParse(_currentInput);
      if (inputVal == null) {
        _setError("Error");
        return;
      }

      if (_operand1 == null) {
        _operand1 = inputVal;
      } else if (_op != null) {
        // optional chaining: 2 + 3 + 4 (evaluates as you go)
        final res = _compute(_operand1!, inputVal, _op!);
        if (res == null) return; // error already set
        _operand1 = res;
        _display = _formatNumber(res);
      }

      _currentInput = "";
      _op = op;
      _justEvaluated = false;
    });
  }

  double? _compute(double a, double b, String op) {
    // ===== Feature 3: Error Handling =====
    switch (op) {
      case "+":
        return a + b;
      case "-":
        return a - b;
      case "*":
        return a * b;
      case "/":
        if (b == 0) {
          _setError("Cannot divide by 0");
          return null;
        }
        return a / b;
      default:
        _setError("Error");
        return null;
    }
  }

  void _evaluate() {
    setState(() {
      if (_errorState) return;

      if (_operand1 == null || _op == null || _currentInput.isEmpty) {
        // ===== Feature 3: Error Handling =====
        _setError("Incomplete input");
        return;
      }

      final operand2 = double.tryParse(_currentInput);
      if (operand2 == null) {
        _setError("Error");
        return;
      }

      final res = _compute(_operand1!, operand2, _op!);
      if (res == null) return;

      _display = _formatNumber(res);
      _operand1 = res;
      _currentInput = "";
      _op = null;
      _justEvaluated = true;
    });
  }

  String _clearLabel() {
    // Show "C" if user is mid-typing, else "AC"
    if (_errorState) return "AC";
    return _currentInput.isNotEmpty ? "C" : "AC";
  }

  // ===== UI =====
  @override
  Widget build(BuildContext context) {
    final light = ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
    );

    final dark = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark),
    );

    final theme = _isDark ? dark : light;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Scaffold(
        appBar: AppBar(
          title: const Text("Simple Calculator"),
          actions: [
            IconButton(
              tooltip: _isDark ? "Light mode" : "Dark mode",
              icon: Icon(_isDark ? Icons.wb_sunny_outlined : Icons.nightlight_round),
              onPressed: () => setState(() => _isDark = !_isDark),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _DisplayArea(text: _display),
              const SizedBox(height: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _row([
                        _CalcButton(label: _clearLabel(), onTap: _clearCurrent, isAccent: true),
                        _CalcButton(label: "/", onTap: () => _chooseOperator("/"), isOp: true),
                        _CalcButton(label: "*", onTap: () => _chooseOperator("*"), isOp: true),
                        _CalcButton(label: "-", onTap: () => _chooseOperator("-"), isOp: true),
                      ]),
                      _row([
                        _CalcButton(label: "7", onTap: () => _appendDigit("7")),
                        _CalcButton(label: "8", onTap: () => _appendDigit("8")),
                        _CalcButton(label: "9", onTap: () => _appendDigit("9")),
                        _CalcButton(label: "+", onTap: () => _chooseOperator("+"), isOp: true),
                      ]),
                      _row([
                        _CalcButton(label: "4", onTap: () => _appendDigit("4")),
                        _CalcButton(label: "5", onTap: () => _appendDigit("5")),
                        _CalcButton(label: "6", onTap: () => _appendDigit("6")),
                        _CalcButton(label: "=", onTap: _evaluate, isAccent: true),
                      ]),
                      _row([
                        _CalcButton(label: "1", onTap: () => _appendDigit("1")),
                        _CalcButton(label: "2", onTap: () => _appendDigit("2")),
                        _CalcButton(label: "3", onTap: () => _appendDigit("3")),
                        _CalcButton(label: "0", onTap: () => _appendDigit("0"), flex: 2),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(List<Widget> children) {
    return Expanded(
      child: Row(
        children: children
            .map((w) => Expanded(
                  flex: (w is _CalcButton && w.flex != null) ? w.flex! : 1,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: w,
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _DisplayArea extends StatelessWidget {
  final String text;
  const _DisplayArea({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      alignment: Alignment.bottomRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          text,
          style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w600),
          maxLines: 1,
        ),
      ),
    );
  }
}

class _CalcButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isOp;
  final bool isAccent;
  final int? flex;

  const _CalcButton({
    required this.label,
    required this.onTap,
    this.isOp = false,
    this.isAccent = false,
    this.flex,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Color bg;
    Color fg;

    if (isAccent) {
      bg = scheme.primary;
      fg = scheme.onPrimary;
    } else if (isOp) {
      bg = scheme.secondaryContainer;
      fg = scheme.onSecondaryContainer;
    } else {
      bg = scheme.surfaceVariant;
      fg = scheme.onSurfaceVariant;
    }

    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 18),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
      ),
    );
  }
}