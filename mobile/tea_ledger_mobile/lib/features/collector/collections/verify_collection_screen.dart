import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_providers.dart';
import '../collection_requests/collection_request_model.dart';
import '../settlement/tea_price/tea_price_model.dart';
import '../settlement/tea_price/tea_price_repository.dart';
import 'collection_weight_input.dart';

class VerifyCollectionScreen extends ConsumerStatefulWidget {
  const VerifyCollectionScreen({super.key, required this.request, required this.weights, required this.collectedAt, required this.onConfirm, required this.onEdit, required this.isSaving, this.errorMessage});
  final CollectionRequest request;
  final CollectionWeightInput weights;
  final DateTime collectedAt;
  final Future<void> Function() onConfirm;
  final VoidCallback onEdit;
  final bool isSaving;
  final String? errorMessage;
  @override ConsumerState<VerifyCollectionScreen> createState() => _VerifyCollectionScreenState();
}

class _VerifyCollectionScreenState extends ConsumerState<VerifyCollectionScreen> {
  static const navy = Color(0xFF193358), background = Color(0xFFF5F7FA), border = Color(0xFFE1E5EB), muted = Color(0xFF68717D), dark = Color(0xFF17212C), red = Color(0xFFB42318), amber = Color(0xFF965700);
  final money = NumberFormat('#,##0.00', 'en'), weightFormat = NumberFormat('#,##0.00#', 'en');
  TeaPrice? price; String? priceError; bool loadingPrice = true, confirming = false;
  bool get busy => widget.isSaving || confirming;
  DateTime get localDate => widget.collectedAt.toUtc().add(const Duration(hours: 5, minutes: 30));
  @override void initState() { super.initState(); Future.microtask(_loadPrice); }
  Future<void> _loadPrice() async {
    try {
      final history = await TeaPriceRepository(ref.read(apiClientProvider)).getPriceHistory();
      final matches = history.where((p) => p.matchesMonth(localDate) && !p.effectiveFrom.toUtc().isAfter(widget.collectedAt.toUtc()) && p.pricePerKg.isFinite && p.pricePerKg > 0).toList()..sort((a,b) => b.effectiveFrom.compareTo(a.effectiveFrom));
      if (mounted) setState(() { price = matches.isEmpty ? null : matches.first; priceError = price == null ? 'No applicable tea price is available for this collection date.' : null; loadingPrice = false; });
    } catch (_) { if (mounted) setState(() { priceError = 'Tea price could not be loaded. The server will determine the applicable price when synced.'; loadingPrice = false; }); }
  }
  String kg(double v) => '${weightFormat.format(v)} kg';
  String rs(double v) => 'Rs. ${money.format(v)}';
  Widget card(Widget child) => Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)), child: child);
  Widget row(String label, String value, {Color color = dark, bool bold = false}) => Row(children: [Expanded(child: Text(label, style: const TextStyle(color: muted, fontSize: 13))), const SizedBox(width: 12), Flexible(child: Text(value, textAlign: TextAlign.right, style: TextStyle(color: color, fontSize: 13, fontWeight: bold ? FontWeight.w600 : FontWeight.w500))) ]);
  @override Widget build(BuildContext context) {
    final w = widget.weights, income = price == null || w.validate() != null ? null : w.finalWeight * price!.pricePerKg;
    return Material(color: background, child: ListView(padding: const EdgeInsets.fromLTRB(16,14,16,24), children: [
      card(Row(children: [CircleAvatar(radius:20, backgroundColor: const Color(0xFFD8E4FC), child: Text(widget.request.initials, style: const TextStyle(color: navy, fontWeight: FontWeight.w600))), const SizedBox(width:12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.request.farmerName, style: const TextStyle(color: dark, fontWeight: FontWeight.w600)), Text('Request #TR-${widget.request.id.replaceAll('-', '').toUpperCase().substring(0, widget.request.id.replaceAll('-', '').length.clamp(0, 8))} · ${DateFormat('dd MMM yyyy, HH:mm').format(localDate)}', style: const TextStyle(color: muted, fontSize: 11))]))])), const SizedBox(height:12),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Weights', style: TextStyle(color:dark,fontSize:15,fontWeight:FontWeight.w600)), const SizedBox(height:12), row('Gross weight',kg(w.grossWeight)), const SizedBox(height:8), row('Bag tare deduction','− ${kg(w.bagWeight)}',color:red), const SizedBox(height:8), row('Water reduction','− ${kg(w.waterReduction)}',color:red), if(w.otherReduction>0) ...[const SizedBox(height:8),row('Other reduction','− ${kg(w.otherReduction)}',color:red)], const Divider(height:20,color:border), row('Net weight',kg(w.finalWeight),color:navy,bold:true)])), const SizedBox(height:12),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Value',style:TextStyle(color:dark,fontSize:15,fontWeight:FontWeight.w600)), const SizedBox(height:12), if(loadingPrice) const LinearProgressIndicator(minHeight:2,color:navy) else ...[row('Price (${DateFormat('MMM yyyy').format(localDate)})',price == null ? 'Unavailable' : '${rs(price!.pricePerKg)} / kg'), const SizedBox(height:8), row('Estimated income',income == null ? 'Not calculated' : rs(income),bold:true), if(priceError != null) Text(priceError!,style:const TextStyle(color:amber,fontSize:12))]])), const SizedBox(height:12),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFE8EDF9),borderRadius:BorderRadius.circular(12)),child:const Text('Final weight and income are verified by the server when you save or sync. If you are offline, measurements will be saved on this device until a connection is available.',style:TextStyle(color:navy,fontSize:13))), if(widget.errorMessage != null) ...[const SizedBox(height:12),Text(widget.errorMessage!,style:const TextStyle(color:red))], const SizedBox(height:12),
      SizedBox(height:48,child:ElevatedButton(onPressed:busy||loadingPrice||w.validate()!=null?null:() async { setState(()=>confirming=true); try { await widget.onConfirm(); } finally { if(mounted)setState(()=>confirming=false); } },style:ElevatedButton.styleFrom(backgroundColor:navy,foregroundColor:Colors.white),child:busy?const CircularProgressIndicator(color:Colors.white):const Text('Confirm & save'))), const SizedBox(height:12), SizedBox(height:48,child:OutlinedButton(onPressed:busy?null:widget.onEdit,child:const Text('Edit weights')))
    ]));
  }
}
