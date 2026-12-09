RSpec.describe BCN::Import do
  subject(:import) { described_class.new(:n_diplome_sise, export, directory:).call }

  let(:directory) { Pathname(Dir.mktmpdir) }
  let(:imported_file) { directory.join('n_diplome_sise.csv') }

  after { FileUtils.remove_entry(directory) }

  def committed(codes)
    imported_file.write("code,libelle\n#{codes.map { |code| "#{code},LIBELLE #{code}" }.join("\n")}\n")
  end

  context 'with a comma separated export starting with a BOM' do
    let(:export) do
      "﻿diplome_sise,libelle_intitule_1,libelle_intitule_2\n" \
        "2300013,SOCIOLOGIE,\n" \
        "1000002,\"ACTION COMMERCIALE,  ASSURANCE\",BANQUE  \n"
    end

    it 'writes the codes sorted with their libelle, intitules joined and spaces squeezed' do
      import

      expect(imported_file.read).to eq(<<~CSV)
        code,libelle
        1000002,"ACTION COMMERCIALE, ASSURANCE - BANQUE"
        2300013,SOCIOLOGIE
      CSV
    end
  end

  context 'with a semicolon separated export' do
    subject(:import) { described_class.new(:v_mef_stat_11, export, directory:).call }

    let(:export) { "﻿mef_stat_11;libelle_court;libelle_long\n23830034403;TLEPRO;TLEPRO METIERS DE LA SECURITE\n" }

    it 'writes the codes with their libelle' do
      import

      expect(directory.join('v_mef_stat_11.csv').read).to eq("code,libelle\n23830034403,TLEPRO METIERS DE LA SECURITE\n")
    end
  end

  context 'when the export lacks a column declared in the registry' do
    let(:export) { "diplome_sise,libelle_intitule_1\n2300013,SOCIOLOGIE\n" }

    it 'refuses it and leaves the committed file untouched' do
      committed(%w[2300013])

      expect { import }.to raise_error(described_class::Refused, /lacks column\(s\) libelle_intitule_2/)
      expect(imported_file.read).to include('LIBELLE 2300013')
    end
  end

  context 'when a code appears twice with the same libelle' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n2300013,SOCIOLOGIE,\n2300013,SOCIOLOGIE  ,\n" }

    it 'keeps it once' do
      import

      expect(imported_file.read).to eq("code,libelle\n2300013,SOCIOLOGIE\n")
    end
  end

  context 'when a code declared ambiguous in the registry appears with different libelles' do
    subject(:import) { described_class.new(:v_mef_stat_11, export, directory:).call }

    let(:export) { "mef_stat_11;libelle_long\n44110099901;FCIL 3\n44110099901;FCND 5\n23830034403;TLEPRO\n" }

    it 'omits it from the file and reports it' do
      expect(import.omitted_codes).to eq(%w[44110099901])
      expect(directory.join('v_mef_stat_11.csv').read).to eq("code,libelle\n23830034403,TLEPRO\n")
    end
  end

  context 'when a code appears twice with different libelles' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n2300013,SOCIOLOGIE,\n2300013,ETHNOLOGIE,\n" }

    it 'refuses it' do
      expect { import }.to raise_error(described_class::Refused, /code 2300013 appears 2 times/)
    end
  end

  context 'when the export repeats a column of the registry' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_1,libelle_intitule_2\n0012345,WRONG,RIGHT,\n" }

    it 'refuses it, unable to tell which one holds the libelle' do
      expect { import }.to raise_error(described_class::Refused, /repeats column\(s\) libelle_intitule_1/)
    end
  end

  context 'when a record has fewer fields than the header' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n0012345,A\n" }

    it 'refuses it rather than writing a truncated libelle' do
      expect { import }.to raise_error(described_class::Refused, /record 1 has 2 fields, the header has 3/)
    end
  end

  context 'when a record has a blank code' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n2300013,SOCIOLOGIE,\n\"\",WRONG,\n" }

    it 'refuses it' do
      expect { import }.to raise_error(described_class::Refused, /record 2 has a blank code/)
    end
  end

  context 'when a code has a blank libelle' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n2300013,   ,\n" }

    it 'refuses it' do
      expect { import }.to raise_error(described_class::Refused, /code 2300013 has a blank libelle/)
    end
  end

  context 'when the export loses more than 5% of the committed codes' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n#{(1..94).map { |code| "#{code},X," }.join("\n")}\n" }

    it 'refuses it as truncated' do
      committed(1..100)

      expect { import }.to raise_error(described_class::Refused, /loses 6 of 100 committed codes/)
    end
  end

  context 'when the export loses 5% of the committed codes' do
    let(:export) { "diplome_sise,libelle_intitule_1,libelle_intitule_2\n#{(1..95).map { |code| "#{code},X," }.join("\n")}\n" }

    it 'imports it' do
      committed(1..100)

      expect(import.removed_codes.size).to eq(5)
    end
  end
end
