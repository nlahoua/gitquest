// Plattform-Stub fuer Web-Audio-Synthese (Nicht-Web).

/// Spielt auf Web einen synthetisierten UI-Ton ueber `AudioContext`.
///
/// Auf nativen Plattformen liefert der Stub `false`, damit [SystemFeedbackKanal]
/// auf `SystemSound.play` zurueckfaellt.
bool spieleWebTon({required bool hinweis}) => false;
