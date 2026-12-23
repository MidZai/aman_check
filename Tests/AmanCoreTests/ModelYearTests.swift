import Testing
import Foundation
@testable import AmanCore

/// Numéros de série fictifs : seuls les caractères de date (4e et 5e sur 12, ou 3e à 5e sur 11) comptent.
@Suite("Année du modèle · jamais d'année incertaine")
struct ModelYearTests {
    private func year(_ id: String, cpu: String?, serial: String? = nil) -> Int? {
        let brand = cpu.map { "Intel(R) Core(TM) \($0) CPU @ 2.20GHz" }
        return DeviceProfile.make(modelIdentifier: id, detected: .init(cpuBrand: brand, serialNumber: serial)).model?.certainYear
    }

    @Test("Date de fabrication lue dans un numéro de série de 12 caractères")
    func twelveCharacterSerial() {
        #expect(SerialDate.candidates("C02V1XXXXXXX") == [SerialDate(year: 2017, week: 27)])
        #expect(SerialDate.candidates("C02TYXXXXXXX") == [SerialDate(year: 2017, week: 27)])
        #expect(SerialDate.candidates("C02P1XXXXXXX") == [SerialDate(year: 2015, week: 1)])
        #expect(SerialDate.candidates("C02ZYXXXXXXX") == [SerialDate(year: 2019, week: 53)])
        // Les lettres recommencent en 2020 : les deux dates sont possibles.
        #expect(SerialDate.candidates("C02D1XXXXXXX") == [SerialDate(year: 2010, week: 27), SerialDate(year: 2020, week: 27)])
    }

    @Test("Date de fabrication lue dans un ancien numéro de 11 caractères ; rien pour un numéro illisible")
    func otherSerials() {
        #expect(SerialDate.candidates("H0036XXXXXX") == [SerialDate(year: 2000, week: 36), SerialDate(year: 2010, week: 36)])
        for serial in ["", "XXXXXXXXXX", "Not Available", "C02A1XXXXXXX", "C02V0XXXXXXX", "H0099XXXXXX", "System Serial#"] {
            #expect(SerialDate.candidates(serial).isEmpty, "\(serial)")
        }
    }

    @Test("Portables : le processeur soudé suffit, même sans numéro de série",
          arguments: [("MacBookPro10,1", "i7-3615QM", 2012), ("MacBookPro10,1", "i7-3840QM", 2013),
                      ("MacBookPro10,2", "i5-3230M", 2013), ("MacBookPro11,1", "i5-4258U", 2013), ("MacBookPro11,1", "i7-4578U", 2014),
                      ("MacBookPro11,2", "i7-4750HQ", 2013), ("MacBookPro11,3", "i7-4980HQ", 2014),
                      ("MacBookPro15,1", "i7-8750H", 2018), ("MacBookPro15,1", "i9-9980HK", 2019),
                      ("MacBookPro15,2", "i5-8259U", 2018), ("MacBookPro15,2", "i7-8569U", 2019),
                      ("MacBookAir6,1", "i5-4250U", 2013), ("MacBookAir6,2", "i5-4260U", 2014),
                      ("MacBookAir7,2", "i5-5250U", 2015), ("MacBookAir7,2", "i5-5350U", 2017)])
    func solderedProcessor(id: String, cpu: String, expected: Int) {
        #expect(year(id, cpu: cpu) == expected)
    }

    @Test("MacBook Pro 15 pouces Vega : vendu dès novembre 2018, pas seulement en 2019")
    func vega2018() {
        #expect(year("MacBookPro15,3", cpu: "i9-8950HK") == 2018)
        #expect(year("MacBookPro15,3", cpu: "i9-9880H") == 2019)
        #expect(year("MacBookPro15,3", cpu: nil) == nil)
    }

    @Test("Processeur commun aux deux années : la date de fabrication décide, sauf autour du lancement")
    func sharedProcessor() {
        #expect(year("MacBookAir7,2", cpu: "i7-5650U", serial: "C02R1XXXXXXX") == 2015)
        #expect(year("MacBookAir7,2", cpu: "i7-5650U", serial: "C02W1XXXXXXX") == 2017)
        #expect(year("MacBookAir7,2", cpu: "i7-5650U", serial: "C02TQXXXXXXX") == nil)  // semaine du lancement
        #expect(year("MacBookAir7,2", cpu: "i7-5650U") == nil)
        #expect(year("MacBookAir6,2", cpu: "i7-4650U", serial: "C02L1XXXXXXX") == 2013)
        #expect(year("MacBookAir6,2", cpu: "i7-4650U", serial: "C02N1XXXXXXX") == 2014)
    }

    @Test("MacBook Pro 13 Retina MD212 : même référence sous 2012 et 2013 chez Apple")
    func md212() {
        #expect(year("MacBookPro10,2", cpu: "i5-3210M", serial: "C02JTXXXXXXX") == 2012)
        #expect(year("MacBookPro10,2", cpu: "i5-3210M", serial: "C02L1XXXXXXX") == nil)
        #expect(year("MacBookPro10,2", cpu: "i5-3210M") == nil)
    }

    @Test("iMac : processeur remplaçable, il ne suffit jamais seul")
    func socketedIMac() {
        #expect(year("iMac15,1", cpu: "i5-4690") == nil)
        #expect(year("iMac15,1", cpu: "i7-4790K", serial: "C02NTXXXXXXX") == 2014)
        #expect(year("iMac15,1", cpu: "i5-4590", serial: "C02Q5XXXXXXX") == 2015)
        #expect(year("iMac15,1", cpu: "i7-4790K", serial: "C02Q5XXXXXXX") == nil)  // 2015 avec processeur changé, ou 2014 tardif
        #expect(year("iMac13,1", cpu: "i5-3330S", serial: "C02JTXXXXXXX") == 2012)
        #expect(year("iMac13,1", cpu: "i3-3225", serial: "C02L1XXXXXXX") == 2013)
        #expect(year("iMac13,1", cpu: "i5-3330S", serial: "C02L1XXXXXXX") == nil)
    }

    @Test("Mac Pro : seule la date compte ; un Mac Pro 2009 modifié en 5,1 n'a pas d'année")
    func macPro() {
        #expect(year("MacPro5,1", cpu: nil, serial: "H0045XXXXXX") == 2010)
        #expect(year("MacPro5,1", cpu: nil, serial: "C07G1XXXXXXX") == 2010)
        #expect(year("MacPro5,1", cpu: nil, serial: "C07K1XXXXXXX") == 2012)
        #expect(year("MacPro5,1", cpu: nil, serial: "H0920XXXXXX") == nil)
        #expect(year("MacPro5,1", cpu: nil, serial: "H0010XXXXXX") == nil)
        #expect(year("MacPro5,1", cpu: nil) == nil)
    }

    @Test("Preuves contradictoires ou processeur inconnu : pas d'année")
    func contradictions() {
        #expect(year("MacBookAir7,2", cpu: "i5-5350U", serial: "C02R1XXXXXXX") == nil)  // processeur 2017, fabriqué début 2016
        #expect(year("MacBookPro15,1", cpu: "i7-1234H") == nil)
        #expect(year("MacBookPro15,1", cpu: "i7-8750H i7-9750H") == nil)
        #expect(year("MacBookPro15,1", cpu: nil) == nil)
    }

    @Test("Modèle vendu une seule année : l'année ne dépend d'aucune preuve")
    func singleYear() {
        #expect(year("MacBookPro16,1", cpu: nil) == 2019)
        #expect(MacModelCatalog.model(for: "Mac16,1")?.certainYear == 2024)
    }

    @Test("Profil simulé : les preuves du Mac hôte ne servent pas")
    func simulated() {
        let p = DeviceProfile.make(modelIdentifier: "MacBookPro15,1", detected: .init(cpuBrand: "Intel(R) Core(TM) i7-8750H CPU"), simulated: true)
        #expect(p.model?.certainYear == nil)
    }

    @Test("Chaque modèle vendu deux années a sa règle, et inversement")
    func everyAmbiguousModelHasARule() {
        let ambiguous = Set(MacModelCatalog.all.filter { $0.alsoYear != nil }.flatMap(\.identifiers))
        #expect(ambiguous == Set(ModelYear.rules.keys))
    }

    @Test("Sans preuve, le titre reste propre : ni année, ni parenthèses vides")
    func titleWithoutYear() {
        for id in ModelYear.rules.keys {
            let title = DeviceProfile.make(modelIdentifier: id).displayName
            #expect(!title.contains("()") && title.range(of: "20[0-9][0-9]", options: .regularExpression) == nil, "\(id) : \(title)")
        }
        #expect(DeviceProfile.make(modelIdentifier: "MacPro5,1").displayName == "Mac Pro")
    }

    @Test("Titre et rapport : l'année certaine, ou aucune")
    func displayed() throws {
        let known = DeviceProfile.make(modelIdentifier: "MacBookPro15,1", detected: .init(cpuBrand: "Intel(R) Core(TM) i7-8750H CPU @ 2.20GHz"))
        let unknown = DeviceProfile.make(modelIdentifier: "MacBookPro15,1")
        #expect(known.displayName.contains("2018") && !known.displayName.contains("2019"))
        #expect(!unknown.displayName.contains("201"))
        #expect(IdentityCollector.modelYearMeasurement(for: known).value == .int(2018))
        let missing = IdentityCollector.modelYearMeasurement(for: unknown)
        #expect(missing.value == nil && missing.status == .unavailable)
        // Relu depuis le JSON d'un rapport : l'année reste tranchée, et le numéro de série n'y est pas.
        let withSerial = DeviceProfile.make(modelIdentifier: "MacBookAir7,2", detected: .init(cpuBrand: "i7-5650U", serialNumber: "C02W1XXXXXXX"))
        let data = try JSONEncoder().encode(withSerial)
        #expect(try JSONDecoder().decode(DeviceProfile.self, from: data).model?.certainYear == 2017)
        #expect(!String(decoding: data, as: UTF8.self).contains("C02W1"))
    }
}
