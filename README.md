# UMR-process-SNP
Pipeline for processing SNPs from UMR-seq data

## 1. Trimmomatic

Trim Illumina Adapters from raw sequencing reads. The provided script ran on a different server so might require some adjustments.
Pretty much default trimmomatic except this one uses Nextera instead of TruSeq since this is what is used for UMR-seq

```
java -jar trimmomatic.jar PE -threads 12 -phred33 ${SEED}_L003_R1.fastq.gz ${SEED}_H3WGVDSX5_L003_R2.fastq.gz -baseout ${WD}/trim/${SEED}.fq.gz \
ILLUMINACLIP:/mnt/tools/trimmomatic/share/trimmomatic-0.39-2/adapters/NexteraPE-PE.fa:2:30:10:8:true \
LEADING:3 TRAILING:3 SLIDINGWINDOW:4:15 MINLEN:36
```

## 2. BWA

Makes ure to index the reference first with

`bwa-mem2 index PN40024.v4.REF.fasta`

Then normal bwa paired end calling. Followed by coordinate sorting to enable deduplication afterwards

```
bwa-mem2 mem -t 8 ${WD}/ref/PN40024.v4.REF.fasta \
${WD}/trim/${SEED}_1P.fq.gz ${WD}/trim/${SEED}_2P.fq.gz | \
samtools sort -@ 4 -o ${WD}/map/${SEED}.bam
```

## 3. Markdup

Use Picard to remove PCR-duplicates from data, based on same mapping coordinates
Maybe unneccesary but I set it to remove PCR-duplicates and not just flag them.
Maybe it makes more sense to call `Mark Duplicates` from within GATK since they are now one toolset

```
picard MarkDuplicates \
-I ${WD}/map/${SEED}.bam \
-O ${WD}/mark_dup/${SEED}_dedup.bam \
-M ${WD}/mark_dup/${SEED}_dedup.stats \
-ASO coordinate -REMOVE_DUPLICATES true
```
## 4. Prepare BAMs for SNP-calling

### Add Read-groups to trace SNPs back to individual samples later

```
gatk AddOrReplaceReadGroups -I ${BAMD}/${SAMPLE}_dedup.bam -O ${WD}/${SAMPLE}_dedup_rg.bam -RGLB riesling_umr -RGPL illumina -RGPU ${RGPU} -RGSM ${SAMPLE}
```

### Index BAM-Files

```
samtools index ${WD}/${SAMPLE}_dedup_rg.bam
```

### Prepare reference file

```
gatk CreateSequenceDictionary -R ../ref/PN40024.v4.REF.fasta
samtools faidx ../ref/PN40024.v4.REF.fasta
```

## 5. Run Haplotype Caller

```
gatk HaplotypeCaller --native-pair-hmm-threads 4 -R ${BASED}/ref/${REF}.fasta -I ${WD}/${SAMPLE}_dedup_rg.bam -O ${WD}/${SAMPLE}_dedup_rg.gvcf.gz -ERC GVCF
```

## 6. Run GenomicsDB

```
gatk --java-options "-Xmx40g -Xms40g" GenomicsDBImport \
--genomicsdb-workspace-path ${WD}/snpdb/${CONTIG} \
--sample-name-map ${WD}/gatk/libs.list --tmp-dir ${WD}/tmp \
--reader-threads 10 --genomicsdb-vcf-buffer-size 1000000 \
-L ${CONTIG}
```

## 7. Generate VCF from Database

```
gatk --java-options "-Xmx24g -Xms4g" GenotypeGVCFs \
    -R  ${REF} \
    -V gendb://${BASED}/snpdb/${SEED} \
    -O ${WD}/${SEED}.vcf.gz
```

## 8. Refine VCF-files

Mostly filters low quality Variants

```
gatk --java-options "-Xmx24g -Xms4g" VariantFiltration \
    -R  ${REF} \
    -V ${BASED}/vcf/${SEED}.vcf.gz \
    -O ${WD}/${SEED}_flagfilt.vcf.gz \
    --filter-name "QD" \
    --filter-expression "QD < 2.0" \
    --filter-name "FS" \
    --filter-expression "FS > 60.0" \
    --filter-name "MG" \
    --filter-expression "MQ < 40.0" \
    --filter-name "MQRankSum" \
    --filter-expression "MQRankSum < -12.5" \
    --filter-name "ReadPosRankSum" \
    --filter-expression "ReadPosRankSum < -8.0"

```

SNPs were filtered for quality depth< 2.0, fisher strand > 60.0, MQ < 40.0, MQRankSum < -12.5 et ReadPosRankSum < - 8.0.

QD =	Quality by depth

QUAL deivieded by AD (average depth) field. Normalises the quality of a variant by coverage. Higher is better

FS =	Fisher strand bias

Estimation of the strnad bias of a variant based on Fishers exact test. Outputs a phred scale p-value. The higher the output value, the more likely there is to be bias. More bias is indicative of false positive calls.

MMQ =	MappingQuality

Median mapping quality of reads supporting each allele. Higher is better

MQRankSum = Rank sum test for mapping qualities of REF versus ALT reads

Compares the quality of a alternate base calls versus reference base calls in a variant. 0 means equaly likeyly. positive means more likely alternate base call. neagtive more likley reference base call

(Only works on variants that have reads supporting reference and an alternate base)

ReadPosRankSum = Rank sum test for relative positioning of REF versus ALT alleles within reads (ReadPosRankSum)

Checks wether reference or alternate basecalls have a bias towards being at the end of a sequencing read

0 means no bias. negative means alternate allele found more often at the end of a read. Positive reference allele found more often at the end of a read

## 9. Filter Flaged Entries

```
vcftools --gzvcf ${BASED}/flag_vcf_1a/${SEED}_flagfilt.vcf.gz --recode --remove-filtered-all --stdout | bgzip > ${WD}/${SEED}_filt.vcf.gz
tabix -p vcf ${WD}/${SEED}_filt.vcf.gz
```

## 10. Filter out rare variants

```
vcftools --gzvcf ${BASED}/filtered_vcf_a/${SEED}_filt.vcf.gz --recode --minDP 3 --max-missing 0.5 --maf 0.05 --min-meanDP 5 --stdout | bgzip > ${WD}/${SEED}_filt.vcf.gz
tabix -p vcf ${WD}/${SEED}_filt.vcf.gz
```

minDP = minimum depth for variant in a genotype to be counted
max-missing = maximum  fraction of samples missing variant in dataset 
maf = minor allele frequency
min-meanDP = minimum average depth of variant across all genotypes

## 11. Merge VCFs from all Chromosomes

```
gatk GatherVcfs -I ${IND}/chr01_filt.vcf.gz \
-I ${IND}/chr02_filt.vcf.gz \
-I ${IND}/chr03_filt.vcf.gz \
-I ${IND}/chr04_filt.vcf.gz \
-I ${IND}/chr05_filt.vcf.gz \
-I ${IND}/chr06_filt.vcf.gz \
-I ${IND}/chr07_filt.vcf.gz \
-I ${IND}/chr08_filt.vcf.gz \
-I ${IND}/chr09_filt.vcf.gz \
-I ${IND}/chr10_filt.vcf.gz \
-I ${IND}/chr11_filt.vcf.gz \
-I ${IND}/chr12_filt.vcf.gz \
-I ${IND}/chr13_filt.vcf.gz \
-I ${IND}/chr14_filt.vcf.gz \
-I ${IND}/chr15_filt.vcf.gz \
-I ${IND}/chr16_filt.vcf.gz \
-I ${IND}/chr17_filt.vcf.gz \
-I ${IND}/chr18_filt.vcf.gz \
-I ${IND}/chr19_filt.vcf.gz \
-I ${IND}/chrUn_filt.vcf.gz \
-O ${WD}/Ries_allchr_filt.vcf.gz
```
