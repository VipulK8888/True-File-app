/// Client-side safeguard blocking silly, trivial (Sec. 3(5) BNS), or unnecessary
/// non-criminal FIR requests inside the chatbot flow before draft creation.
class ComplaintGuard {
  static bool hasSeriousOffenceContext(String text) {
    final low = text.toLowerCase();
    if (RegExp(
      r'\b(phone|mobile|iphone|smartphone|laptop|macbook|tablet|ipad|bike|motorcycle|scooter|car|vehicle|gold|chain|ring|jewel|jewellery|jewelry|bag|laptop bag|purse|wallet|cash|atm|debit card|credit card|passport|aadhaar|pan card|pen\s*drive|pendrive|usb drive|hard\s*disk|camera|watch|assault|beat|beaten|hit|stab|knife|gun|pistol|weapon|injury|blood|hospital|robbery|robbed|snatch|snatched|burglar|housebreak|break\s*in|kidnap|abduct|murder|kill|rape|molest|stalk|blackmail|extort|sextortion|cyber|phishing|otp|upi|scam|fraud|hacked|morphed|dowry|domestic violence|acid)\b',
    ).hasMatch(low)) {
      return true;
    }
    return RegExp(r'\b(\d{4,}|thousand|lakh|lac|crore)\b').hasMatch(low);
  }

  /// Returns structured refusal payload when [text] clearly requests an FIR for a
  /// silly, trivial, consumer-refund, civil-noise, or accidental-loss matter; returns
  /// null when the input should continue through the standard AI interview.
  static Map<String, dynamic>? evaluateForBlockedFir(
    String text, {
    String activeLanguage = 'English',
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final low = trimmed.toLowerCase();
    final serious = hasSeriousOffenceContext(low);

    final isSillyTrivial = !serious &&
        RegExp(
          r'\b(pen(?!\s*drive)|pens|kalam|pencil|pencils|eraser|rubber|sharpener|ruler|scale|notebook|notebooks|textbook|homework|chalk|duster|marker|highlighter|tiffin|lunch\s*box|lunchbox|water\s*bottle|bottle|umbrella|slipper|chappal|sandal|shoes|socks|handkerchief|rumal|rumaal|comb|toothbrush|soap|spoon|plate|cup|mug|biscuit|chocolate|candy|toffee|chips|maggi|samosa|ice\s*cream|cookie|test message|just testing|timepass|prank|just kidding|joke|nothing happened|sample fir|demo test|stared at me|staring at me|looked at me|made a face|unfollowed me|blocked me|left me on read|did not reply|unfriended me|took my seat|took my chair|spilled water|ate my food|ate my lunch)\b',
        ).hasMatch(low);

    final isConsumer = !RegExp(r'\b(assault|threatened to kill|hacked|otp scam|phishing|phished)\b').hasMatch(low) &&
        RegExp(
          r'\b(consumer|defective product|warranty|refund|ecommerce|amazon|flipkart|zomato|swiggy|customer care|service center|bad food|airline delay|hotel booking|billing overcharge|damaged parcel|delivery not received|poor service)\b',
        ).hasMatch(low);

    final isLostOnly = !RegExp(r'\b(stole|stolen|theft|snatch|pickpocket|robbed|robbery|thief)\b').hasMatch(low) &&
        RegExp(
          r'\b(lost phone|lost mobile|lost passport|lost wallet|misplaced|dropped|missing document|sim lost)\b',
        ).hasMatch(low);

    final isCivilMinor = !serious &&
        !RegExp(r'\b(stole|stolen|theft|robbery|snatch|burglar|assault|murder|fraud|scam|cyber)\b').hasMatch(low) &&
        RegExp(
          r'\b(loud music|noise complaint|parking dispute|tenant|landlord|rent agreement|civil suit|property boundary|loan repayment delay|cheque bounce|salary delay)\b',
        ).hasMatch(low);

    if (!isSillyTrivial && !isConsumer && !isLostOnly && !isCivilMinor) {
      return null;
    }

    String branchCode = 'TRIVIAL_NOT_ALLOWABLE';
    String crimeBranch = 'Trivial / Silly Matter (FIR Not Permitted – Sec. 3(5) BNS)';
    String reason =
        'Petty or slight-harm incidents (such as a stolen/missing pen, pencil, eraser, stationery, snacks, or classroom pranks) fall under Section 3(5) BNS, 2023 ("Act causing slight harm") and do not qualify for a Police FIR. Resolve it directly or through your school, hostel, or workplace authority.';
    String warning =
        'NOT ELIGIBLE FOR FIR: TrueFile does not allow filing a Police FIR for silly or trivial matters like a stolen pen or everyday petty disputes.';
    List<String> consequences = [
      'Section 3(5) BNS, 2023 (Act Causing Slight Harm): Law excludes petty harms that ordinary people resolve outside police stations.',
      'Section 217 BNS, 2023: Filing non-serious or misleading complaints wastes police authority and can bring up to 1 year imprisonment and/or fine.',
      'Immediate Refusal: Police stations will not register a criminal FIR for trivial personal stationery or pranks.',
    ];
    List<Map<String, dynamic>> portals = const [];
    String helpline = 'Resolve locally / School-Office Authority';

    if (isConsumer) {
      branchCode = 'CONSUMER_COURT';
      crimeBranch = 'Consumer Court / Consumer Dispute';
      reason =
          'Product defects, warranty issues, billing overcharges, or refund disputes belong to the National Consumer Helpline / Consumer Commission—not a criminal Police FIR.';
      warning = 'FIR NOT ALLOWED: Consumer/refund issues must go to the Consumer Commission rather than a Police FIR.';
      consequences = [
        'Police Station Refusal: Police cannot enforce commercial refunds or warranty replacements under a criminal FIR.',
        'Section 217 / 248 BNS, 2023: Giving a commercial dispute a false criminal colour carries criminal liability.',
        'Use Official Consumer Remedies: Contact National Consumer Helpline (1915) or E-Daakhil.',
      ];
      portals = [
        {'portal_name': 'National Consumer Helpline (NCH)', 'official_url': 'https://consumerhelpline.gov.in/'},
      ];
      helpline = '1915 (National Consumer Helpline)';
    } else if (isLostOnly) {
      branchCode = 'LOST_PROPERTY_NCR';
      crimeBranch = 'Lost Property / e-Lost Report (Non-Cognizable – Sec. 174 BNSS)';
      reason =
          'Accidental loss or misplacement without theft or snatching is handled via an e-Lost / Missing Article report (and CEIR IMEI blocking for phones) instead of a criminal FIR.';
      warning = 'FIR NOT ALLOWED: Accidental loss without crime is reported via e-Lost / CEIR rather than a criminal FIR.';
      consequences = [
        'Non-Cognizable Status: Without theft or snatching, police treat lost property as an e-Lost entry under Sec. 174 BNSS.',
        'Section 217 BNS, 2023: Falsely claiming accidental loss was theft carries up to 1 year imprisonment and/or fine.',
      ];
      portals = [
        {'portal_name': 'CEIR Lost Mobile Portal', 'official_url': 'https://www.ceir.gov.in/'},
      ];
      helpline = '112 / State Citizen e-Lost';
    } else if (isCivilMinor) {
      branchCode = 'CIVIC_OR_TRIVIAL_MATTER';
      crimeBranch = 'Civil / Civic / Non-Cognizable Dispute';
      reason =
          'Purely civil, tenant-landlord, parking, loan repayment, cheque bounce, or noise disputes require Civil Court, Municipal, or Sec. 174 BNSS action rather than a criminal FIR.';
      warning = 'FIR NOT ALLOWED: Purely civil or civic disputes cannot be filed as a criminal Police FIR.';
      consequences = [
        'Non-Cognizable Matter (Sec. 174 BNSS): Police cannot initiate criminal arrest/investigation without Magistrate direction.',
        'Section 217 & 248 BNS, 2023: Misrepresenting civil disputes as criminal offences exposes you to prosecution.',
      ];
      portals = const [];
      helpline = '112 / Legal Aid (NALSA 15100)';
    }

    String reply;
    if (activeLanguage == 'Hindi') {
      reply =
          'क्षमा करें, TrueFile इस विषय के लिए पुलिस FIR ड्राफ्ट बनाने की अनुमति नहीं देता है।\n\n'
          'कारण: $crimeBranch\n$reason\n\n'
          'यदि कोई वास्तविक गंभीर संज्ञेय अपराध (जैसे मोबाइल/वाहन चोरी, मारपीट, साइबर धोखाधड़ी) हुआ है, तो कृपया उसका विवरण दें।';
    } else if (activeLanguage == 'Marathi') {
      reply =
          'क्षमस्व, TrueFile या कारणासाठी पोलिस FIR मसुदा तयार करण्याची परवानगी देत नाही.\n\n'
          'कारण: $crimeBranch\n$reason\n\n'
          'जर खरोखर गंभीर दखलपात्र गुन्हा (उदा. मोबाईल/वाहन चोरी, मारहाण, सायबर फसवणूक) घडला असेल तर कृपया त्याचा तपशील द्या.';
    } else {
      reply =
          'FIR Drafting Not Allowed: TrueFile cannot create a Police FIR for this request.\n\n'
          'Reason: $crimeBranch\n$reason\n\n'
          'Please only file an FIR for genuine serious offences (e.g., phone/vehicle theft, assault, robbery, or cyber fraud).';
    }

    return {
      'reply': reply,
      'classification': {
        'branch_code': branchCode,
        'crime_branch': crimeBranch,
        'branch_reason': reason,
        'helpline': helpline,
        'is_unnecessary_fir': true,
        'allow_fir_draft': false,
        'unnecessary_fir_warning': warning,
        'unnecessary_fir_consequences': consequences,
        'recommended_portals': portals,
      },
    };
  }
}
