import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';

const Map<String, List<String>> _tips = {
  'dashboard-positive-net': [
    "Comenzás el año con viento a favor. Asegurá una porción en el cofre para los meses que vienen.",
    "El mar está calmo este mes. Excelente momento para fortalecer la madera de tus metas.",
    "Con aguas tranquilas, cada moneda que guardás hoy es velocidad para tu travesía de mañana.",
    "Tus finanzas respiran. Disfrutá de la cubierta soleada y seguí sumando al fondo de reserva.",
    "La brisa sopla constante. Tu orden financiero de hoy te dará tranquilidad en alta mar.",
    "Llegamos a mitad de año con el barco nivelado. Un gran momento para celebrar tu constancia.",
    "Navegás con ligereza. Recordá que guardar recursos en calma es la sabiduría del viejo marinero.",
    "El horizonte se ve despejado. Disfrutá de la estabilidad y de no tener deudas agitando el agua.",
    "Tus decisiones financieras te traen paz. Estás timoneando con total madurez.",
    "Buenas corrientes este mes. Un extra en tu cofre hoy te dará un puerto más seguro mañana.",
    "El año se encamina al final y tu timón sigue firme. Disfrutá esta tranquilidad financiera.",
    "Cerrás el ciclo con saldo a favor. Disfrutá de los logros de tu viaje y prepará el cofre de año nuevo.",
  ],
  'dashboard-negative-net': [
    "Enero suele traer resaca de oleaje. No te castigues, ajustá las velas de tus gastos y esperá la calma.",
    "El mar está un poco agitado este mes. No intentes luchar contra la marea, reducí consumos hormiga hoy.",
    "Marejada alta. A veces hay que soltar peso extra de la bodega. ¿Qué gastos de este mes podés evitar?",
    "Viento en contra detectado. Timoneá despacio y priorizá solo lo esencial para mantener a flote la barca.",
    "El nivel del agua bajó un poco. No te desesperes; el puerto de la austeridad temporal es seguro.",
    "Mitad de año y el oleaje presiona. Tomate un día para revisar tu rumbo financiero y respirá hondo.",
    "Frío en la cubierta y marea movida. Cuidá tus gastos fijos; la tormenta siempre agota sus fuerzas.",
    "Si la marea de gastos sube, echá el ancla por unos días. Comprar menos hoy es respirar más mañana.",
    "El viento sopla fuerte en contra. Es momento de reefear velas y no gastar en lo innecesario.",
    "Un pequeño bache en el arrecife. No te culpes; reacomodá tus prioridades y el mar volverá a calmarse.",
    "Fin de año cerca y gastos altos. No te dejes llevar por la corriente consumista; protegé tu paz mental.",
    "Las fiestas traen marejada de gastos. Decí no a las compras impulsivas; el mejor regalo es tu tranquilidad.",
  ],
  'goals-archipelago-header': [
    "Cada moneda es una tabla del barco. Ahorrar hoy es construir un casco más resistente para mañana.",
    "Tus metas son las islas de tu mapa de navegación. Cada aporte te acerca una milla más.",
    "El ahorro constante es como la corriente sutil: parece no moverse, pero te lleva lejísimos.",
    "No importa cuán pequeño sea el ahorro de este mes; lo que vale es mantener la brújula apuntando al norte.",
    "Guardar recursos en el cofre es garantizar que no te falten provisiones en alta mar.",
    "Tus ahorros son tu salvavidas en momentos de tormenta. Mantenelo inflado y listo.",
    "El capitán previsor nunca se queda sin agua dulce. Tu ahorro es tu reserva de paz.",
    "Visualizá la meta final como la costa dorada. Cada pequeño paso te saca del agua fría.",
    "Construir un fondo de ahorro es asegurarte de que vos controlás el rumbo, no las emergencias.",
    "Un cofre lleno es sinónimo de sueños con viento en popa. Seguí alimentando tus metas.",
    "La constancia en el ahorro vence a cualquier tormenta imprevista. Estás haciendo un gran trabajo.",
    "Un gran año de ahorro se construye día a día. Celebrá tu disciplina y tu paz mental.",
  ],
  'allocate-dialog-helmsman': [
    "Estás sembrando tu primer viento a favor del año. Gran decisión.",
    "Esta asignación es una caricia a tu tranquilidad futura. Seguí así.",
    "Tu cofre se hace más pesado y seguro. El timón te responde con más firmeza.",
    "Cada Bs. ahorrado hoy es una ola menos que golpeará tu barca en el futuro.",
    "Estás invirtiendo en tu propia libertad de navegar hacia donde elijas.",
    "Una asignación firme a mitad de camino. Estás cuidando al capitán del futuro.",
    "Asegurando la carga para la segunda mitad de la travesía. Excelente maniobra.",
    "Tu disciplina es tu mejor brújula. Sentite orgulloso de priorizar tu paz mental.",
    "Un paso más cerca de la costa de tus sueños. Cada aporte cuenta.",
    "Estás blindando tu velero contra las corrientes inesperadas.",
    "Últimos tramos del año. Tu constancia es el mejor motor de este barco.",
    "Terminás el año cuidándote. Esta asignación es tu mejor autorregalo.",
  ],
  'transactions-filter-consumption': [
    "Antes de gastar, pensá: ¿esta compra te da tranquilidad o te ata a la costa por más tiempo?",
    "El consumo impulsivo es como un remolino en el agua. Respirá hondo y dejalo pasar.",
    "Cada gasto evitado hoy es un viento suave que te permite avanzar más rápido a tu meta.",
    "El equipaje pesado hunde el bote. Mantené tus gastos livianos para navegar sin esfuerzo.",
    "El dinero es tu tiempo a bordo. ¿Vale la pena cambiar tus horas de paz por este objeto?",
    "Revisá tus gastos fijos como quien busca filtraciones de agua en el casco del velero.",
    "No busques llenar vacíos emocionales con compras rápidas. El mar interior se calma con respiración.",
    "Dejar pasar una oferta no es perder una oportunidad; es ganar tranquilidad financiera.",
    "Gastar con conciencia es el verdadero timoneo inteligente. Sos el dueño de tu rumbo.",
    "¿Es una necesidad de tu travesía o un capricho del oleaje? Distinguir te da paz.",
    "La tentación de fin de año es fuerte. Mantené el ancla firme en tus metas de ahorro.",
    "Regalar paz mental y tiempo es más valioso que cualquier objeto costoso. Simplificá tu Navidad.",
  ],
  'transaction-dialog-high-expense': [
    "Un gasto grande en enero es una ola alta. Si es vital para tu viaje, timonealo con calma; si no, dejalo ir.",
    "Las grandes olas requieren que afirmes los pies en cubierta. Pensalo dos veces antes de firmar.",
    "¿Esta salida de dinero compromete tu combustible para el resto de la travesía mensual?",
    "Los desembolsos grandes alteran el centro de gravedad del velero. Asegurá tu estabilidad primero.",
    "Gastar en grande es aceptable si tu cofre de reservas está lleno. ¿Cómo está tu fondo de paz hoy?",
    "Una decisión importante para tu bodega. Asegurate de que este gasto aporte valor real a tu viaje.",
    "No dejes que una compra grande te deje a la deriva. Confiá en tu criterio pero mirá el saldo.",
    "El capitán sabio mide la profundidad del agua antes de lanzar un ancla pesada. Pensá este gasto.",
    "¿Este gasto expande tu horizonte o te encadena al puerto de las deudas? Decidí con calma.",
    "Un desembolso de gran tamaño. Hacé una pausa, respirá tres veces y decidí si es el momento ideal.",
    "Evitá los gastos grandes de último momento. Proteger tus reservas es tu prioridad.",
    "La marea navideña tienta a gastar en grande. Cuidá tu cofre; la paz de enero vale más.",
  ],
};

String getFinancialTip(String situation, DateTime date) {
  final list = _tips[situation];
  if (list == null) {
    return "";
  }
  final index = (date.month - 1) % 12;
  return list[index];
}

/// Reusable luxury card component to display captain nautical financial tips.
class CaptainTipLuxuryCard extends StatelessWidget {
  final String? situation;
  final String? customTip;
  final String? title;
  final IconData? icon;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final DateTime? date;

  const CaptainTipLuxuryCard({
    super.key,
    this.situation,
    this.customTip,
    this.title,
    this.icon,
    this.margin,
    this.padding,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    final tipText = customTip ??
        (situation != null ? getFinancialTip(situation!, date ?? DateTime.now()) : '');

    if (tipText.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0E9D3),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A6767).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A6767).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon ?? MingCuteIcons.mgc_compass_3_line,
              color: const Color(0xFF2A6767),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null && title!.isNotEmpty) ...[
                  Text(
                    title!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2A6767),
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  '“$tipText”',
                  style: const TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF544245),
                    height: 1.45,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
