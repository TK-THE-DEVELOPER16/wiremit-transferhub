
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const TransferHubApp());
}

// Change this if your API is hosted somewhere else.
const String apiBaseUrl = 'http://127.0.0.1:8000';

class ApiService {
  Future<List<dynamic>> getTransfers(int customerId) async {
    final response = await http
        .get(Uri.parse('$apiBaseUrl/customers/$customerId/transfers'))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Could not load transfers.');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  Future<Map<String, dynamic>> createTransfer({
    required int customerId,
    required int recipientId,
    required double amount,
  }) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/transfers'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'customer_id': customerId,
        'recipient_id': recipientId,
        'amount': amount,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 201) {
      throw Exception(
        data['detail']?.toString() ?? 'Transfer could not be created.',
      );
    }

    return data as Map<String, dynamic>;
  }

  Future<void> cancelTransfer(int transferId) async {
    final response = await http.patch(
      Uri.parse('$apiBaseUrl/transfers/$transferId/cancel'),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['detail'] ?? 'Could not cancel transfer.');
    }
  }

  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/health'))
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

class TransferHubApp extends StatelessWidget {
  const TransferHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF16834A);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wiremit TransferHub',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF6F8F7),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final ApiService api = ApiService();

  int selectedIndex = 0;
  int customerId = 1;

  List<dynamic> transfers = [];
  bool loading = true;
  bool apiConnected = false;
  String? error;

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  Future<void> refreshData() async {
    setState(() {
      loading = true;
      error = null;
    });

    final connected = await api.checkHealth();

    if (!connected) {
      if (!mounted) return;
      setState(() {
        apiConnected = false;
        loading = false;
        error = 'Cannot connect to the API. Check Docker and try again.';
      });
      return;
    }

    try {
      final result = await api.getTransfers(customerId);

      if (!mounted) return;
      setState(() {
        apiConnected = true;
        transfers = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        apiConnected = true;
        loading = false;
        error = e.toString();
      });
    }
  }

  double get totalAmount => transfers.fold(
        0.0,
        (sum, item) => sum + _number(item['amount']),
      );

  int get pendingCount =>
      transfers.where((t) => t['status'] == 'PENDING').length;

  int get paidCount =>
      transfers.where((t) => t['status'] == 'PAID').length;

  double get totalFees =>
      transfers.fold(0.0, (sum, t) => sum + _number(t['fee']));

  static double _number(dynamic value) =>
      double.tryParse(value.toString()) ?? 0;

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboardPage(),
      transfersPage(),
      NewTransferPage(
        api: api,
        onCreated: () {
          setState(() => selectedIndex = 1);
          refreshData();
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Wiremit',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 23,
            color: Color(0xFF16834A),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 10,
                  color: apiConnected ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 7),
                Text(
                  apiConnected ? 'API Online' : 'API Offline',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off, size: 48),
                        const SizedBox(height: 12),
                        Text(error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: refreshData,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : IndexedStack(
                  index: selectedIndex,
                  children: pages,
                ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
          if (index == 0 || index == 1) refreshData();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transfers',
          ),
          NavigationDestination(
            icon: Icon(Icons.send_outlined),
            selectedIcon: Icon(Icons.send),
            label: 'Send',
          ),
        ],
      ),
    );
  }

  Widget dashboardPage() {
    return RefreshIndicator(
      onRefresh: refreshData,
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'Welcome back!',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 5),
          const Text(
            'Transfer Dashboard',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF16834A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total transfer amount',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Text(
                  '\$${totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${transfers.length} recorded transfers',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          const Text(
            'Overview',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              statCard('Pending', '$pendingCount', Icons.pending_actions),
              statCard('Paid', '$paidCount', Icons.check_circle_outline),
              statCard('Total fees', '\$${totalFees.toStringAsFixed(2)}',
                  Icons.account_balance_wallet_outlined),
              statCard('Customer ID', '$customerId', Icons.person_outline),
            ],
          ),

          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent transfers',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => setState(() => selectedIndex = 1),
                child: const Text('View all'),
              ),
            ],
          ),

          ...transfers.take(5).map(transferTile),
          if (transfers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No transfers found for this customer.'),
            ),
        ],
      ),
    );
  }

  Widget statCard(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF16834A)),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(label, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget transfersPage() {
    return RefreshIndicator(
      onRefresh: refreshData,
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'Transaction History',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Transfers belonging to customer #$customerId',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 18),
          ...transfers.map(transferTile),
          if (transfers.isEmpty)
            const Center(child: Text('No transactions available.')),
        ],
      ),
    );
  }

  Widget transferTile(dynamic transfer) {
    final status = transfer['status']?.toString() ?? 'UNKNOWN';
    final id = transfer['id'];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE5F3EA),
          child: const Icon(Icons.swap_horiz, color: Color(0xFF16834A)),
        ),
        title: Text(
          'Transfer #$id',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${transfer['created_at'] ?? ''}\nRecipient #${transfer['recipient_id']}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\$${_number(transfer['total']).toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: status == 'PAID'
                    ? Colors.green
                    : status == 'PENDING'
                        ? Colors.orange
                        : Colors.grey,
              ),
            ),
          ],
        ),
        onTap: () => showTransferDetails(transfer),
      ),
    );
  }

  void showTransferDetails(dynamic transfer) {
    final status = transfer['status']?.toString() ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Transfer #${transfer['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${transfer['customer_id']}'),
            Text('Recipient: ${transfer['recipient_id']}'),
            Text('Amount: \$${transfer['amount']}'),
            Text('Fee: \$${transfer['fee']}'),
            Text('Total: \$${transfer['total']}'),
            Text('Status: $status'),
            Text('Created: ${transfer['created_at']}'),
          ],
        ),
        actions: [
          if (status == 'PENDING')
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  await api.cancelTransfer(transfer['id'] as int);
                  showMessage('Transfer cancelled successfully.');
                  refreshData();
                } catch (e) {
                  showMessage(e.toString());
                }
              },
              child: const Text(
                'Cancel transfer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class NewTransferPage extends StatefulWidget {
  final ApiService api;
  final VoidCallback onCreated;

  const NewTransferPage({
    super.key,
    required this.api,
    required this.onCreated,
  });

  @override
  State<NewTransferPage> createState() => _NewTransferPageState();
}

class _NewTransferPageState extends State<NewTransferPage> {
  final customerController = TextEditingController(text: '1');
  final recipientController = TextEditingController(text: '1');
  final amountController = TextEditingController();

  bool submitting = false;

  double get amount =>
      double.tryParse(amountController.text) ?? 0;

  double get fee => amount > 0
      ? (amount * 0.03).clamp(2.0, double.infinity)
      : 0;

  double get total => amount + fee;

  @override
  void dispose() {
    customerController.dispose();
    recipientController.dispose();
    amountController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> submitTransfer() async {
    final customerId = int.tryParse(customerController.text);
    final recipientId = int.tryParse(recipientController.text);

    if (customerId == null || recipientId == null) {
      showMessage('Enter valid customer and recipient IDs.');
      return;
    }

    if (amount < 10 || amount > 1000) {
      showMessage('Amount must be between \$10 and \$1,000.');
      return;
    }

    setState(() => submitting = true);

    try {
      final result = await widget.api.createTransfer(
        customerId: customerId,
        recipientId: recipientId,
        amount: amount,
      );

      if (!mounted) return;

      showMessage('Transfer #${result['id']} created successfully!');
      widget.onCreated();
    } catch (e) {
      showMessage(e.toString());
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Send Money',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Create a new transfer securely.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 25),

        const Text('Customer ID'),
        const SizedBox(height: 8),
        TextField(
          controller: customerController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.person_outline),
            hintText: 'Enter customer ID',
          ),
        ),

        const SizedBox(height: 18),
        const Text('Recipient ID'),
        const SizedBox(height: 8),
        TextField(
          controller: recipientController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.account_circle_outlined),
            hintText: 'Enter recipient ID',
          ),
        ),

        const SizedBox(height: 18),
        const Text('Transfer amount (USD)'),
        const SizedBox(height: 8),
        TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.attach_money),
            hintText: 'Enter amount',
          ),
        ),

        const SizedBox(height: 25),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                summaryRow('Transfer amount', '\$${amount.toStringAsFixed(2)}'),
                const SizedBox(height: 12),
                summaryRow('Transfer fee', '\$${fee.toStringAsFixed(2)}'),
                const Divider(height: 25),
                summaryRow(
                  'Total payable',
                  '\$${total.toStringAsFixed(2)}',
                  bold: true,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fee: 3% of amount, with a minimum charge of \$2.00.',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 25),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: submitting ? null : submitTransfer,
            icon: submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: Text(submitting ? 'Processing...' : 'Create transfer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16834A),
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 20 : 15,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
