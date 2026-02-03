import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const MedocApp());
}

// -------------------- Models --------------------

enum ClaimStatus { draft, submitted, approved, rejected, partiallySettled }

class Bill {
  String id;
  String description;
  double amount;

  Bill({required this.id, required this.description, required this.amount});
}

class Advance {
  String id;
  DateTime date;
  double amount;

  Advance({required this.id, required this.date, required this.amount});
}

class Claim {
  String id;
  String patientName;
  DateTime createdDate;
  List<Bill> bills;
  List<Advance> advances;
  ClaimStatus status;
  String? remarks;

  Claim({
    required this.id,
    required this.patientName,
    required this.createdDate,
    this.bills = const [],
    this.advances = const [],
    this.status = ClaimStatus.draft,
    this.remarks,
  });

  double get totalBillAmount => bills.fold(0, (sum, item) => sum + item.amount);
  double get totalAdvances => advances.fold(0, (sum, item) => sum + item.amount);
  double get pendingAmount => totalBillAmount - totalAdvances;
}

// -------------------- State Management --------------------

class ClaimRepository extends ChangeNotifier {
  static final ClaimRepository _instance = ClaimRepository._internal();
  factory ClaimRepository() => _instance;
  ClaimRepository._internal() {
    // Dummy Data
    _claims.add(Claim(
      id: '101',
      patientName: "Rahul Sharma",
      createdDate: DateTime.now().subtract(const Duration(days: 2)),
      bills: [Bill(id: '1', description: 'MRI Scan', amount: 5000)],
      status: ClaimStatus.submitted,
    ));
    _claims.add(Claim(
      id: '102',
      patientName: "Anita Desai",
      createdDate: DateTime.now().subtract(const Duration(days: 5)),
      bills: [
        Bill(id: '2', description: 'Consultation', amount: 800),
        Bill(id: '3', description: 'Blood Tests', amount: 1200),
      ],
      advances: [Advance(id: 'a1', date: DateTime.now(), amount: 1000)],
      status: ClaimStatus.partiallySettled,
    ));
  }

  final List<Claim> _claims = [];
  List<Claim> get claims => List.unmodifiable(_claims);

  void addClaim(Claim claim) {
    _claims.add(claim);
    notifyListeners();
  }

  void updateClaim(Claim updatedClaim) {
    final index = _claims.indexWhere((c) => c.id == updatedClaim.id);
    if (index != -1) {
      _claims[index] = updatedClaim;
      notifyListeners();
    }
  }
}

// -------------------- UI Components --------------------

class MedocApp extends StatelessWidget {
  const MedocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medoc Health Claims',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
        cardTheme: CardTheme(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.only(bottom: 12),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    ClaimRepository().addListener(_refresh);
  }

  @override
  void dispose() {
    ClaimRepository().removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final claims = ClaimRepository().claims;
    final totalClaims = claims.length;
    final pendingValue = claims.fold(0.0, (sum, c) => sum + c.pendingAmount);

    return Scaffold(
      appBar: AppBar(title: const Text('Medoc Claims Manager')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ClaimEditorScreen()),
          );
        },
        label: const Text("New Claim"),
        icon: const Icon(Icons.add),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _buildStatCard("Total Claims", "$totalClaims", Colors.blue)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard("Pending Value", "₹${pendingValue.toStringAsFixed(0)}", Colors.orange)),
              ],
            ),
            const SizedBox(height: 24),
            const Text("Recent Claims", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
            const SizedBox(height: 12),
            if (claims.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: Text("No claims found."))),
            ...claims.map((claim) => _buildClaimCard(context, claim)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildClaimCard(BuildContext context, Claim claim) {
    Color statusColor;
    switch (claim.status) {
      case ClaimStatus.draft: statusColor = Colors.grey; break;
      case ClaimStatus.submitted: statusColor = Colors.blue; break;
      case ClaimStatus.approved: statusColor = Colors.green; break;
      case ClaimStatus.rejected: statusColor = Colors.red; break;
      case ClaimStatus.partiallySettled: statusColor = Colors.orange; break;
    }

    return Card(
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ClaimEditorScreen(claim: claim)),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(claim.patientName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      claim.status.name.toUpperCase(),
                      style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Total Bill: ₹${claim.totalBillAmount}", style: const TextStyle(color: Colors.grey)),
                  Text("Pending: ₹${claim.pendingAmount}", style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ClaimEditorScreen extends StatefulWidget {
  final Claim? claim;
  const ClaimEditorScreen({super.key, this.claim});

  @override
  State<ClaimEditorScreen> createState() => _ClaimEditorScreenState();
}

class _ClaimEditorScreenState extends State<ClaimEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late List<Bill> _bills;
  late List<Advance> _advances;
  late ClaimStatus _status;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.claim?.patientName ?? "");
    _bills = widget.claim?.bills.toList() ?? [];
    _advances = widget.claim?.advances.toList() ?? [];
    _status = widget.claim?.status ?? ClaimStatus.draft;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    
    final newClaim = Claim(
      id: widget.claim?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      patientName: _nameController.text,
      createdDate: widget.claim?.createdDate ?? DateTime.now(),
      bills: _bills,
      advances: _advances,
      status: _status,
    );

    if (widget.claim == null) {
      ClaimRepository().addClaim(newClaim);
    } else {
      ClaimRepository().updateClaim(newClaim);
    }
    Navigator.pop(context);
  }

  double get _totalBill => _bills.fold(0, (sum, b) => sum + b.amount);
  double get _totalAdvance => _advances.fold(0, (sum, a) => sum + a.amount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.claim == null ? "New Claim" : "Edit Claim"),
        actions: [
          IconButton(
            icon: const Icon(Icons.save), 
            onPressed: _save,
            tooltip: 'Save Claim',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  const Text("Claim Status", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ClaimStatus.values.map((s) {
                      return ChoiceChip(
                        label: Text(s.name.toUpperCase(), style: const TextStyle(fontSize: 10)),
                        selected: _status == s,
                        onSelected: (selected) {
                          if (selected) setState(() => _status = s);
                        },
                        selectedColor: Colors.teal[100],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Patient Name", border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
              validator: (v) => v!.isEmpty ? "Required" : null,
            ),
            const SizedBox(height: 16),
            
            Card(
              color: Colors.teal[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildSummaryRow("Total Bill Amount", "₹${_totalBill.toStringAsFixed(2)}"),
                    const Divider(),
                    _buildSummaryRow("Total Paid/Advance", "₹${_totalAdvance.toStringAsFixed(2)}"),
                    const Divider(),
                    _buildSummaryRow("Net Pending Settlement", "₹${(_totalBill - _totalAdvance).toStringAsFixed(2)}", isBold: true),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            _buildSectionHeader("Bills & Charges", () => _addBill(context)),
            if (_bills.isEmpty) const Text("No bills added", style: TextStyle(color: Colors.grey)),
            ..._bills.map((b) => ListTile(
              title: Text(b.description),
              trailing: Text("₹${b.amount}"),
              leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.receipt, color: Colors.white, size: 16)),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            )),

            const SizedBox(height: 24),
            _buildSectionHeader("Advances & Settlements", () => _addAdvance(context)),
            if (_advances.isEmpty) const Text("No advances added", style: TextStyle(color: Colors.grey)),
             ..._advances.map((a) => ListTile(
              title: Text(DateFormat('dd MMM yyyy').format(a.date)),
              trailing: Text("₹${a.amount}"),
              leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.attach_money, color: Colors.white, size: 16)),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            )),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14)),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onAdd) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.teal)),
        TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text("Add"))
      ],
    );
  }

  void _addBill(BuildContext context) {
    final descController = TextEditingController();
    final amountController = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Add Bill"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: descController, decoration: const InputDecoration(labelText: "Description (e.g. X-Ray)")),
          TextField(controller: amountController, decoration: const InputDecoration(labelText: "Amount"), keyboardType: TextInputType.number),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          if (descController.text.isNotEmpty && amountController.text.isNotEmpty) {
            setState(() {
              _bills.add(Bill(
                id: DateTime.now().toString(),
                description: descController.text,
                amount: double.tryParse(amountController.text) ?? 0,
              ));
            });
            Navigator.pop(ctx);
          }
        }, child: const Text("Add")),
      ],
    ));
  }

  void _addAdvance(BuildContext context) {
    final amountController = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Add Advance"),
      content: TextField(controller: amountController, decoration: const InputDecoration(labelText: "Amount"), keyboardType: TextInputType.number),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          if (amountController.text.isNotEmpty) {
            setState(() {
              _advances.add(Advance(
                id: DateTime.now().toString(),
                date: DateTime.now(),
                amount: double.tryParse(amountController.text) ?? 0,
              ));
            });
            Navigator.pop(ctx);
          }
        }, child: const Text("Add")),
      ],
    ));
  }
}
