
#pragma mark - Countries (same list as Android Margy.COUNTRIES)

static NSString *const FBCountriesCSV =
    @"us|310|410|AT&T|United States\n"
    @"nl|204|08|KPN|Netherlands\n"
    @"gb|234|30|EE|United Kingdom\n"
    @"de|262|01|Telekom|Germany\n"
    @"fr|208|01|Orange|France\n"
    @"es|214|01|Movistar|Spain\n"
    @"it|222|01|TIM|Italy\n"
    @"se|240|01|Telia|Sweden\n"
    @"pl|260|03|Orange|Poland\n"
    @"ua|255|03|Kyivstar|Ukraine\n"
    @"kz|401|01|Beeline|Kazakhstan\n"
    @"ru|250|01|MTS|Russia\n"
    @"tr|286|01|Turkcell|Turkey\n"
    @"br|724|06|Vivo|Brazil\n"
    @"mx|334|03|Telcel|Mexico\n"
    @"ca|302|220|Telus|Canada\n"
    @"au|505|01|Telstra|Australia\n"
    @"jp|440|10|NTT Docomo|Japan\n"
    @"kr|450|05|SK Telecom|South Korea\n"
    @"in|404|10|Airtel|India\n"
    @"id|510|10|Telkomsel|Indonesia\n"
    @"vn|452|01|Viettel|Vietnam\n"
    @"th|520|01|AIS|Thailand\n"
    @"ph|515|02|Globe|Philippines\n"
    @"by|257|01|A1|Belarus\n"
    @"md|259|01|Orange|Moldova\n"
    @"ge|282|01|Geocell|Georgia\n"
    @"am|283|01|Beeline|Armenia\n"
    @"az|400|01|Azercell|Azerbaijan\n"
    @"uz|434|04|Beeline|Uzbekistan\n"
    @"kg|437|01|Beeline|Kyrgyzstan\n"
    @"tj|436|01|Babilon|Tajikistan\n"
    @"lt|246|01|Telia|Lithuania\n"
    @"lv|247|01|LMT|Latvia\n"
    @"ee|248|01|Telia|Estonia\n"
    @"fi|244|91|Elisa|Finland\n"
    @"no|242|01|Telenor|Norway\n"
    @"dk|238|01|TDC|Denmark\n"
    @"ie|272|01|Vodafone|Ireland\n"
    @"pt|268|01|Vodafone|Portugal\n"
    @"gr|202|01|Cosmote|Greece\n"
    @"cz|230|01|T-Mobile|Czechia\n"
    @"sk|231|01|Orange|Slovakia\n"
    @"hu|216|30|Telekom|Hungary\n"
    @"ro|226|01|Vodafone|Romania\n"
    @"bg|284|01|A1|Bulgaria\n"
    @"rs|220|03|Telekom|Serbia\n"
    @"hr|219|01|T-Mobile|Croatia\n"
    @"at|232|01|A1|Austria\n"
    @"ch|228|01|Swisscom|Switzerland\n"
    @"be|206|01|Proximus|Belgium\n"
    @"il|425|01|Partner|Israel\n"
    @"ae|424|02|Etisalat|United Arab Emirates\n"
    @"sa|420|01|STC|Saudi Arabia\n"
    @"eg|602|01|Orange|Egypt\n"
    @"za|655|10|Vodacom|South Africa\n"
    @"ng|621|30|MTN|Nigeria\n"
    @"ar|722|34|Personal|Argentina\n"
    @"cl|730|01|Entel|Chile\n"
    @"co|732|01|Claro|Colombia\n"
    @"pe|716|06|Movistar|Peru\n"
    @"nz|530|01|Vodafone|New Zealand\n"
    @"my|502|12|Maxis|Malaysia\n"
    @"sg|525|01|Singtel|Singapore\n"
    @"pk|410|01|Mobilink|Pakistan\n"
    @"bd|470|01|Grameenphone|Bangladesh\n"
    @"cn|460|00|China Mobile|China\n"
    @"tw|466|92|Chunghwa|Taiwan\n"
    @"hk|454|00|CSL|Hong Kong\n"
    @"mo|455|01|CTM|Macau\n"
    @"mn|428|99|Mobicom|Mongolia\n"
    @"lk|413|02|Dialog|Sri Lanka\n"
    @"np|429|01|Nepal Telecom|Nepal\n"
    @"mm|414|01|MPT|Myanmar\n"
    @"kh|456|01|Cellcard|Cambodia\n"
    @"la|457|01|LTC|Laos\n"
    @"af|412|01|AWCC|Afghanistan\n"
    @"ir|432|11|MCI|Iran\n"
    @"iq|418|20|Zain|Iraq\n"
    @"jo|416|01|Zain|Jordan\n"
    @"lb|415|01|Alfa|Lebanon\n"
    @"sy|417|01|Syriatel|Syria\n"
    @"kw|419|02|Zain|Kuwait\n"
    @"qa|427|01|Ooredoo|Qatar\n"
    @"bh|426|01|Batelco|Bahrain\n"
    @"om|422|02|Omantel|Oman\n"
    @"ye|421|01|SabaFon|Yemen\n"
    @"cy|280|01|Cytamobile|Cyprus\n"
    @"mt|278|01|Vodafone|Malta\n"
    @"is|274|01|Siminn|Iceland\n"
    @"lu|270|01|POST|Luxembourg\n"
    @"si|293|41|Telekom|Slovenia\n"
    @"ba|218|90|BH Telecom|Bosnia and Herzegovina\n"
    @"me|297|01|One|Montenegro\n"
    @"mk|294|01|Telekom|North Macedonia\n"
    @"al|276|01|One|Albania\n"
    @"ma|604|00|Orange|Morocco\n"
    @"dz|603|01|Mobilis|Algeria\n"
    @"tn|605|02|Tunisie Telecom|Tunisia\n"
    @"ly|606|00|Libyana|Libya\n"
    @"sd|634|01|Zain|Sudan\n"
    @"et|636|01|Ethio Telecom|Ethiopia\n"
    @"ke|639|02|Safaricom|Kenya\n"
    @"tz|640|04|Vodacom|Tanzania\n"
    @"ug|641|01|Airtel|Uganda\n"
    @"rw|635|10|MTN|Rwanda\n"
    @"gh|620|01|MTN|Ghana\n"
    @"ci|612|03|Orange|Cote d'Ivoire\n"
    @"sn|608|01|Orange|Senegal\n"
    @"cm|624|01|MTN|Cameroon\n"
    @"ao|631|02|Unitel|Angola\n"
    @"zm|645|01|Airtel|Zambia\n"
    @"zw|648|04|Econet|Zimbabwe\n"
    @"mz|643|04|Vodacom|Mozambique\n"
    @"mg|646|04|Telma|Madagascar\n"
    @"cd|630|01|Vodacom|DR Congo\n"
    @"ve|734|04|Movistar|Venezuela\n"
    @"ec|740|00|Movistar|Ecuador\n"
    @"bo|736|02|Entel|Bolivia\n"
    @"py|744|02|Claro|Paraguay\n"
    @"uy|748|01|Antel|Uruguay\n"
    @"cr|712|01|Kolbi|Costa Rica\n"
    @"pa|714|01|+Movil|Panama\n"
    @"gt|704|01|Claro|Guatemala\n"
    @"hn|708|02|Tigo|Honduras\n"
    @"sv|706|01|Claro|El Salvador\n"
    @"ni|710|21|Claro|Nicaragua\n"
    @"do|370|02|Claro|Dominican Republic\n"
    @"cu|368|01|Cubacel|Cuba\n"
    @"jm|338|050|Digicel|Jamaica\n"
    @"pr|330|110|Claro|Puerto Rico\n"
    @"tt|374|12|bmobile|Trinidad and Tobago\n"
    @"fj|542|01|Vodafone|Fiji\n"
    @"pg|537|03|Digicel|Papua New Guinea\n"
    @"tm|438|01|MTS|Turkmenistan\n"
    @"mv|472|01|Dhiraagu|Maldives\n"
    @"bt|402|11|B-Mobile|Bhutan\n"
    @"bn|528|11|DST|Brunei\n"
    @"gl|290|01|Tusass|Greenland\n"
    @"ad|213|03|Andorra Telecom|Andorra\n"
    @"mc|212|01|Monaco Telecom|Monaco\n"
    @"li|295|01|Swisscom|Liechtenstein\n"
    @"sm|292|01|TIM|San Marino\n"
    @"xx|001|01|Двойка|Страна невыученных уроков\n"
    @"aq|001|03|Penguin Mobile|Antarctica\n"
    @"xa|001|02|Poseidon|Atlantis\n"
    @"xp|999|99|Jolly Roger|Pirate Republic\n";

static NSArray<NSArray<NSString *> *> *FBCountryRows(void) {
    static NSArray *rows = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *list = [NSMutableArray array];
        for (NSString *line in [FBCountriesCSV componentsSeparatedByString:@"\n"]) {
            NSArray *parts = [line componentsSeparatedByString:@"|"];
            if (parts.count >= 5) [list addObject:parts];
        }
        rows = list;
    });
    return rows;
}

static NSArray<NSString *> *FBCountryLabels(void) {
    static NSArray *labels = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *list = [NSMutableArray array];
        for (NSArray<NSString *> *row in FBCountryRows()) {
            [list addObject:[NSString stringWithFormat:@"%@ — %@ · %@", row[4], row[3], row[0].uppercaseString]];
        }
        labels = list;
    });
    return labels;
}

static NSArray<NSString *> *FBCountryRowForISO(NSString *iso) {
    NSString *needle = (iso ?: @"us").lowercaseString;
    for (NSArray<NSString *> *row in FBCountryRows()) {
        if ([row[0].lowercaseString isEqualToString:needle]) return row;
    }
    return FBCountryRows().firstObject;
}

static void FBApplyCountry(NSArray<NSString *> *row) {
    if (row.count < 5) return;
    FBWriteString(kFBIso, row[0]);
    FBWriteString(kFBMcc, row[1]);
    FBWriteString(kFBMnc, row[2]);
}
