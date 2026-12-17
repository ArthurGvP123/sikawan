import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../services/finance_service.dart';
import '../services/group_service.dart';
import '../services/auth_service.dart';
import '../models/finance_model.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/custom_button.dart';

class GroupFinanceScreen extends StatefulWidget {
  final String groupId;
  const GroupFinanceScreen({super.key, required this.groupId});

  @override
  State<GroupFinanceScreen> createState() => _GroupFinanceScreenState();
}

class _GroupFinanceScreenState extends State<GroupFinanceScreen> {
  final FinanceService _financeService = FinanceService();
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  
  String? _myRole;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeLocaleAndData();
  }

  Future<void> _initializeLocaleAndData() async {
    await initializeDateFormatting('id', null);
    final user = _auth.currentUser;
    if (user != null) {
      final role = await _groupService.getUserRole(widget.groupId, user.uid);
      if (mounted) {
        setState(() {
          _myRole = role;
          _isLoading = false;
        });
      }
    }
  }

  String _formatRp(double amount) {
    return NumberFormat.currency(
      locale: 'id', 
      symbol: 'Rp ', 
      decimalDigits: 0
    ).format(amount);
  }

  void _showAddTransactionForm() {
    final descController = TextEditingController();
    final amountController = TextEditingController();
    String selectedType = "Pemasukan";
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom, 
            left: 24, 
            right: 24, 
            top: 24
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Tambah Transaksi", 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 24),
              
              // Pilihan Jenis Transaksi (Mode Border Saja)
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setModalState(() => selectedType = "Pemasukan"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selectedType == "Pemasukan" ? Colors.green : Colors.grey.shade300,
                            width: selectedType == "Pemasukan" ? 2 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            "Pemasukan", 
                            style: TextStyle(
                              color: selectedType == "Pemasukan" ? Colors.green : Colors.grey.shade600, 
                              fontWeight: FontWeight.bold
                            )
                          )
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setModalState(() => selectedType = "Pengeluaran"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selectedType == "Pengeluaran" ? Colors.redAccent : Colors.grey.shade300,
                            width: selectedType == "Pengeluaran" ? 2 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            "Pengeluaran", 
                            style: TextStyle(
                              color: selectedType == "Pengeluaran" ? Colors.redAccent : Colors.grey.shade600, 
                              fontWeight: FontWeight.bold
                            )
                          )
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController, 
                keyboardType: TextInputType.number, 
                decoration: const InputDecoration(
                  labelText: "Jumlah (Rp)", 
                  prefixIcon: Icon(Icons.money_rounded)
                )
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController, 
                decoration: const InputDecoration(
                  labelText: "Keterangan", 
                  prefixIcon: Icon(Icons.description_outlined)
                )
              ),
              const SizedBox(height: 16),
              
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_rounded, color: Colors.grey),
                title: Text(DateFormat('dd MMMM yyyy', 'id').format(selectedDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context, 
                    initialDate: selectedDate, 
                    firstDate: DateTime(2020), 
                    lastDate: DateTime(2100)
                  );
                  if (picked != null) setModalState(() => selectedDate = picked);
                },
              ),
              const SizedBox(height: 24),
              SiKawanButton(
                text: "Simpan Transaksi",
                onPressed: () async {
                  if (amountController.text.isNotEmpty && descController.text.isNotEmpty) {
                    final tx = FinanceModel(
                      type: selectedType,
                      amount: double.parse(amountController.text),
                      date: selectedDate,
                      description: descController.text.trim(),
                    );
                    await _financeService.addTransaction(widget.groupId, tx);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: const SiKawanHeader(title: "Keuangan"),
      drawer: SiKawanSidebar(isInGroup: true, currentGroupId: widget.groupId),
      floatingActionButton: _myRole == 'Admin' 
          ? Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle, 
                gradient: AppColors.primaryGradient
              ),
              child: FloatingActionButton(
                backgroundColor: Colors.transparent,
                elevation: 0,
                onPressed: _showAddTransactionForm,
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
              ),
            )
          : null,
      body: _isLoading 
      ? const Center(child: CircularProgressIndicator())
      : StreamBuilder<List<FinanceModel>>(
          stream: _financeService.getTransactions(widget.groupId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            
            final transactions = snapshot.data!;
            double totalIncome = 0;
            double totalExpense = 0;

            for (var tx in transactions) {
              if (tx.type == "Pemasukan") {
                totalIncome += tx.amount;
              } else {
                totalExpense += tx.amount;
              }
            }
            double balance = totalIncome - totalExpense;

            return CustomScrollView(
              slivers: [
                // Kartu Ringkasan (Tanpa Gradien)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05), 
                            blurRadius: 20, 
                            offset: const Offset(0, 10)
                          )
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text(
                            "Total Kas", 
                            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5)
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatRp(balance), 
                            style: const TextStyle(
                              color: Colors.black87, 
                              fontSize: 32, 
                              fontWeight: FontWeight.w900, 
                              letterSpacing: -1
                            )
                          ),
                          const SizedBox(height: 24),
                          const Divider(height: 1),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildSummaryItem("Pemasukan", totalIncome, Colors.green),
                              Container(height: 30, width: 1, color: Colors.grey.shade200),
                              _buildSummaryItem("Pengeluaran", totalExpense, Colors.redAccent),
                            ],
                          )
                        ],
                      ),
                    ).animate().fadeIn().slideY(begin: 0.1, end: 0),
                  ),
                ),
                
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      "Riwayat Transaksi", 
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.all(24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final tx = transactions[index];
                        final isIncome = tx.type == "Pemasukan";
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade100),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isIncome ? Colors.green.shade50 : Colors.red.shade50,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                                color: isIncome ? Colors.green : Colors.redAccent,
                                size: 20,
                              ),
                            ),
                            title: Text(tx.description, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(DateFormat('dd MMM yyyy', 'id').format(tx.date)),
                            trailing: Text(
                              "${isIncome ? '+' : '-'} ${_formatRp(tx.amount)}",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: isIncome ? Colors.green : Colors.redAccent,
                              ),
                            ),
                          ),
                        ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.1, end: 0);
                      },
                      childCount: transactions.length,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            );
          },
        ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          label, 
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)
        ),
        const SizedBox(height: 4),
        Text(
          _formatRp(amount), 
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)
        ),
      ],
    );
  }
}