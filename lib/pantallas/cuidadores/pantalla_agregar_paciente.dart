import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../database/database_helper.dart';

class PantallaAgregarPaciente extends StatefulWidget {
  const PantallaAgregarPaciente({super.key});

  @override
  State<PantallaAgregarPaciente> createState() => _PantallaAgregarPacienteState();
}

class _PantallaAgregarPacienteState extends State<PantallaAgregarPaciente> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _parentescoCtrl = TextEditingController();
  final TextEditingController _edadCtrl = TextEditingController();
  final TextEditingController _pesoCtrl = TextEditingController();
  final TextEditingController _alturaCtrl = TextEditingController();
  final TextEditingController _alergiasCtrl = TextEditingController();
  final TextEditingController _medicoCtrl = TextEditingController();

  String? _tipoDiabetes;
  final TextEditingController _hipoCtrl = TextEditingController(text: '70');
  final TextEditingController _hiperCtrl = TextEditingController(text: '180');

  Future<void> _guardarNuevoFamiliar() async {
    final db = DatabaseHelper();
    final usuarioId = await db.obtenerSesionActiva();

    if (usuarioId != null) {
      // Calculamos el IMC antes de guardar
      double peso = double.tryParse(_pesoCtrl.text) ?? 0.0;
      double altura = double.tryParse(_alturaCtrl.text) ?? 0.0;
      double imc = (peso > 0 && altura > 0)
          ? peso / ((altura / 100) * (altura / 100))
          : 0.0;

      await db.insertarPaciente({
        'cuidador_id': usuarioId,
        'nombre': _nombreCtrl.text,
        'parentesco': _parentescoCtrl.text,
        'edad': int.tryParse(_edadCtrl.text) ?? 0,
        'tipo_diabetes': _tipoDiabetes ?? 'Tipo 1',
        'peso': peso,
        'altura': altura,
        'imc': imc,
        'alergias': _alergiasCtrl.text,
        'medico_nombre': _medicoCtrl.text,
        'limite_hipo': double.tryParse(_hipoCtrl.text) ?? 70.0,
        'limite_hiper': double.tryParse(_hiperCtrl.text) ?? 180.0,
        'rango_min': 80.0,
        'rango_max': 130.0,
        'identificacion_completada': 1, // 🟢 Esto quita las leyendas de "incompleto"
      });

      if (!mounted) return;
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C63BB),
      appBar: AppBar(
        title: const Text('Nuevo Familiar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Datos básicos del paciente', style: TextStyle(color: Colors.white70, fontSize: 16)),
              const SizedBox(height: 20),
              _crearCampo('Nombre del familiar', _nombreCtrl, false),
              const SizedBox(height: 15),
              _crearCampo('Parentesco (Ej. Hijo, Abuelo)', _parentescoCtrl, false),
              const SizedBox(height: 15),
              _crearCampo('Edad', _edadCtrl, true),
              const SizedBox(height: 25),

              const Text('Diabetes y Control', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 15),

              // --- ESTE ES EL DROPDOWN ---
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _tipoDiabetes,
                    hint: const Text('Tipo de Diabetes'),
                    items: ['Tipo 1', 'Tipo 2', 'Gestacional'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (val) => setState(() => _tipoDiabetes = val),
                  ),
                ),
              ),

              // 🟢 AQUÍ AGREGAMOS LO NUEVO 🟢
              const SizedBox(height: 25),
              const Text('Información Clínica', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 15),

              Row(
                children: [
                  Expanded(child: _crearCampo('Peso (kg)', _pesoCtrl, true)),
                  const SizedBox(width: 15),
                  Expanded(child: _crearCampo('Altura (cm)', _alturaCtrl, true)),
                ],
              ),
              const SizedBox(height: 15),
              _crearCampo('Alergias', _alergiasCtrl, false),
              const SizedBox(height: 15),
              _crearCampo('Médico Tratante', _medicoCtrl, false),
              // 🟢 FIN DE LO NUEVO 🟢

              const SizedBox(height: 35),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _guardarNuevoFamiliar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D1FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: const Text('Guardar y Añadir', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _crearCampo(String label, TextEditingController ctrl, bool esNumero) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          keyboardType: esNumero ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}